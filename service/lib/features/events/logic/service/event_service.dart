import 'dart:async';
import 'dart:convert';

import 'package:service/dumpling.dart';

/// The Activity of each workspace: what changed, the connection checks, the
/// alerts sent and what retentions deleted. Kept [keepFor], like the run log.
class EventService {
  static const String idPrefix = 'evt_';

  /// The most events a list answers.
  static const int maxEvents = 200;

  /// When the old events and runs are deleted (and on start).
  static const String pruneCron = '30 4 * * *';

  /// What an API key never sees: the alerts and the keys are only the admin's.
  static const Set<SubjectType> _adminOnly = {
    SubjectType.alert,
    SubjectType.apikey,
  };

  final EventTableRepo repo;
  final RunTableRepo runs;
  final WorkspaceService workspaces;
  final _events = StreamController<EventTableData>.broadcast();

  /// How long events and runs are kept (`KEEP_ACTIVITY_FOR`, 90 days by
  /// default; a run with its backup still alive stays: see
  /// [RunTableRepo.deleteBefore]).
  final Duration keepFor;

  EventService()
    : repo = di.find(),
      runs = di.find(),
      workspaces = di.find(),
      keepFor = env.keepActivityFor;

  /// Records [event] and tells who listens. Never throws: an event that
  /// can't be recorded is logged and changes nothing of what it records.
  Future<void> record(NewEvent? event) async {
    if (event == null) return;
    try {
      publish([await save(event)]);
    } catch (e, stackTrace) {
      logger.error(
        'Event not recorded',
        error: e,
        stackTrace: stackTrace,
        fields: {'workspace': event.workspace, 'type': event.type},
      );
    }
  }

  /// Only stores [event]: inside a transaction, which may still fail, the
  /// caller [publish]es once it commits.
  Future<EventTableData> save(NewEvent event) =>
      repo.insert(Secrets.newId(idPrefix), event, utcNow());

  void publish(Iterable<EventTableData> rows) => rows.forEach(_events.add);

  /// The events of [workspace], newest first, at most [limit]; [before], an
  /// event's id, pages to older ones. A [key] doesn't see the alerts nor the
  /// keys.
  Future<List<EventModel>> list(
    String workspace, {
    EventKind? kind,
    ActorKind? actor,
    SubjectType? subjectType,
    String? subjectId,
    String? before,
    ApiKeyPrincipal? key,
    int limit = maxEvents,
  }) async {
    (ConstraintValidatorContext()..field('limit', limit).min(1).max(maxEvents))
        .throwOnFailure();
    await workspaces.get(workspace);
    final rows = await repo.getAll(
      workspace,
      kind: kind,
      actor: actor,
      subjectType: subjectType,
      subjectId: subjectId,
      before: before,
      hidden: key == null ? const {} : _adminOnly,
      limit: limit,
    );
    return [for (final row in rows) EventModel(row)];
  }

  /// The last alert sent by each alert of [workspace], by alert id.
  Future<Map<String, AlertSend>> lastSends(String workspace) async => {
    for (final MapEntry(:key, :value) in (await repo.lastBySubject(
      workspace,
      EventKind.alert,
    )).entries)
      key: AlertSend.fromJson(
        (jsonDecode(value.data) as Map<String, dynamic>)['send']
            as Map<String, dynamic>,
      ),
  };

  /// Every event of [workspace] as it is recorded, until the client leaves:
  /// an event `hello` at once, then an `event` with each one (see
  /// [EventModel]). A [key] doesn't get the alerts nor the keys.
  Future<Stream<ServerSentEvent>> stream(
    String workspace, {
    ApiKeyPrincipal? key,
  }) async {
    await workspaces.get(workspace);
    late final StreamController<ServerSentEvent> controller;
    StreamSubscription<EventTableData>? events;
    controller = StreamController<ServerSentEvent>(
      onListen: () {
        controller.add(
          ServerSentEvent.json({'now': utcNow().toJsonDate()}, event: 'hello'),
        );
        events = _events.stream
            .where(
              (row) =>
                  row.workspaceSlug == workspace &&
                  (key == null || !_adminOnly.contains(row.subjectType)),
            )
            .listen(
              (row) => controller.add(
                ServerSentEvent.json(EventModel(row), event: 'event'),
              ),
            );
      },
      onCancel: () => events?.cancel(),
    );
    return controller.stream;
  }

  /// Deletes the events and the runs older than [keepFor]. Never throws.
  Future<void> prune() async {
    try {
      final cutoff = utcNow().subtract(keepFor);
      final events = await repo.deleteBefore(cutoff);
      final deletedRuns = await runs.deleteBefore(cutoff);
      if (events > 0 || deletedRuns > 0) {
        logger.info(
          'Old activity and runs deleted',
          fields: {'events': events, 'runs': deletedRuns},
        );
      }
    } catch (e, stackTrace) {
      logger.error(
        'Old activity and runs not deleted',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// [prune] now and every day at [pruneCron] (UTC).
  Future<void> startPruning(Scheduler scheduler) async {
    await prune();
    scheduler.cron(pruneCron, utc: true, name: 'prune', task: prune);
  }
}
