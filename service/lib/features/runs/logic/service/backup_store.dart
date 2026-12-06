import 'dart:convert';

import 'package:service/dumpling.dart';

/// What can be done with the file of a run that succeeded.
enum BackupState {
  available('available'),

  /// Its retention deleted it
  deleted('deleted'),

  /// A later run wrote the same object key over it
  replaced('replaced'),

  /// A download found it gone: deleted or moved outside Dumpling
  missing('missing'),

  /// Of before 0.4.0: Dumpling doesn't know its object
  old('old'),

  /// Its destination was deleted, or now points to another bucket
  destinationChanged('destination_changed'),

  /// The last check of its destination: it can't read objects
  readDenied('read_denied');

  final String json;

  const BackupState(this.json);
}

/// The retention of a config: which of its backups go.
abstract final class Retention {
  /// Of [older] (the backups before the newest one, newest first), those
  /// neither among the last [keepLast] (the newest one counts) nor of the
  /// last [keepDays] days: one rule that is null keeps nothing, and with both
  /// null nothing goes. Several runs that wrote the same object are one
  /// backup, the newest of them; [current] is the object of the newest one.
  static List<RunTableData> toDelete(
    List<RunTableData> older, {
    required int? keepLast,
    required int? keepDays,
    required DateTime now,
    String? current,
  }) {
    if (keepLast == null && keepDays == null) return const [];
    final seen = <String>{?current};
    final gone = <RunTableData>[];
    var position = 1;
    for (final run in older) {
      if (!seen.add('${run.destinationId}/${run.objectKey}')) continue;
      final amongLast = keepLast != null && position < keepLast;
      final recent =
          keepDays != null &&
          run.startedAt.isAfter(now.subtract(Duration(days: keepDays)));
      if (!amongLast && !recent) gone.add(run);
      position++;
    }
    return gone;
  }
}

/// The files of the runs in their destinations: what the retention deletes
/// and a download reads. Only objects a run of Dumpling wrote, found by its
/// row: a bucket is never listed.
class BackupStore {
  final RunTableRepo runs;
  final DestinationTableRepo destinations;
  final EventService events;
  final Secrets secrets;

  BackupStore()
    : runs = di.find(),
      destinations = di.find(),
      events = di.find(),
      secrets = Secrets();

  /// What can be done with the file of [run]; null when it has none.
  Future<BackupState?> state(RunTableData run) async {
    if (run.status != RunStatus.success) return null;
    if (run.deletedAt != null) return BackupState.deleted;
    if (run.objectKey == null) return BackupState.old;
    final place = await _place(run);
    if (place == null) return BackupState.destinationChanged;
    if (await runs.replaced(run)) return BackupState.replaced;
    if (run.missingAt != null) return BackupState.missing;
    final check = place.destination.lastCheck;
    final denied =
        check != null &&
        ConnectionCheck.fromJson(jsonDecode(check)).canRead ==
            CheckPermission.denied;
    return denied ? BackupState.readDenied : BackupState.available;
  }

  /// The file of [run] as it comes, with its name and its size when known.
  /// Throws what the destination does.
  Future<({Stream<List<int>> data, int? length, String name})?> open(
    RunTableData run,
  ) async {
    final place = await _place(run);
    if (place == null) return null;
    final file = await place.driver.download(
      place.settings,
      _secrets(place.destination),
      run.objectKey!,
    );
    return (
      data: file.data,
      length: file.length,
      name: run.objectKey!.split('/').last,
    );
  }

  /// After [run] of [config] uploaded its file: deletes the backups its
  /// retention drops, each line of it through [write]. It never throws: what
  /// could not be deleted stays for the next run.
  Future<void> prune(
    ConfigTableData config,
    RunTableData run,
    void Function(String message) write,
  ) async {
    try {
      final gone = Retention.toDelete(
        await runs.backups(config.id),
        keepLast: config.keepLast,
        keepDays: config.keepDays,
        now: utcNow(),
        current: '${run.destinationId}/${run.objectKey}',
      );
      final deleted = <RunTableData>[];
      for (final old in gone) {
        final place = await _place(old);
        // not where it was written, or another config wrote over it
        if (place == null || await runs.replaced(old)) continue;
        try {
          await place.driver.delete(
            place.settings,
            _secrets(place.destination),
            old.objectKey!,
          );
        } on S3ClientException catch (e) {
          write(
            'Retention: could not delete ${old.location}: ${clipText('$e')}',
          );
          if (e.status == 403) {
            await notePermissions(
              place.destination,
              canDelete: CheckPermission.denied,
            );
          }
          break;
        }
        await runs.markDeleted(old.destinationId!, old.objectKey!, utcNow());
        await notePermissions(
          place.destination,
          canDelete: CheckPermission.allowed,
        );
        deleted.add(old);
      }
      final n = deleted.length;
      if (n > 0) {
        write('Retention: deleted $n backup${n == 1 ? '' : 's'}');
        logger.info(
          'Retention deleted backups',
          fields: {'config': config.id, 'backups': n},
        );
        await events.record(
          NewEvent(
            workspace: config.workspaceSlug,
            kind: EventKind.retention,
            type: 'retention.deleted',
            actor: Actor.run(run.id, config.name),
            subjectType: SubjectType.config,
            subjectId: config.id,
            subjectName: config.name,
            data: {
              'keep_last': config.keepLast,
              'keep_days': config.keepDays,
              'backups': [
                for (final old in deleted)
                  {
                    'run_id': old.id,
                    'location': old.location,
                    'size_bytes': old.sizeBytes,
                    'started_at': old.startedAt.toJsonDate(),
                  },
              ],
            },
          ),
        );
      }
    } on Exception catch (e, stackTrace) {
      logger.error('Retention failed', error: e, stackTrace: stackTrace);
      write('Retention: failed: ${clipText('$e')}');
    }
  }

  /// How many backups the next run of [config] deletes with this retention.
  Future<int> nextDeletes(
    ConfigTableData config, {
    required int? keepLast,
    required int? keepDays,
  }) async {
    var count = 0;
    final gone = Retention.toDelete(
      await runs.backups(config.id),
      keepLast: keepLast,
      keepDays: keepDays,
      now: utcNow(),
    );
    for (final old in gone) {
      if (await _place(old) != null && !await runs.replaced(old)) count++;
    }
    return count;
  }

  /// After [run] uploaded its file, while its destination isn't known to
  /// read: reads its first byte, which only a real object can tell.
  Future<void> checkRead(RunTableData run) async {
    try {
      final place = await _place(run);
      if (place == null) return;
      final check = place.destination.lastCheck;
      if (check != null &&
          ConnectionCheck.fromJson(jsonDecode(check)).canRead ==
              CheckPermission.allowed) {
        return;
      }
      await notePermissions(
        place.destination,
        canRead: await place.driver.canRead(
          place.settings,
          _secrets(place.destination),
          run.objectKey!,
        ),
      );
    } on Exception catch (e) {
      logger.warning(
        'Could not check the read permission',
        fields: {'run': run.id, 'error': '$e'},
      );
    }
  }

  /// Keeps in the last check of [destination] what a run found it may do
  /// (not [CheckPermission.unknown]: that is no finding).
  Future<void> notePermissions(
    DestinationTableData destination, {
    CheckPermission? canDelete,
    CheckPermission? canRead,
  }) async {
    if (canDelete == CheckPermission.unknown) canDelete = null;
    if (canRead == CheckPermission.unknown) canRead = null;
    if (canDelete == null && canRead == null) return;
    final id = destination.id;
    final stored = (await destinations.get(
      destination.workspaceSlug,
      id,
    ))?.destination.lastCheck;
    final last = stored == null
        ? null
        : ConnectionCheck.fromJson(jsonDecode(stored));
    if ((canDelete == null || canDelete == last?.canDelete) &&
        (canRead == null || canRead == last?.canRead)) {
      return;
    }
    // never tested, but a run just wrote there
    final check =
        (last ??
                ConnectionCheck(
                  status: CheckStatus.connected,
                  durationMs: 0,
                  checkedAt: utcNow(),
                ))
            .withPermissions(canDelete: canDelete, canRead: canRead);
    await destinations.updateLastCheck(id: id, lastCheck: jsonEncode(check));
  }

  /// Where the file of [run] is, or null when it can't be known: a run of
  /// before 0.4.0, a destination deleted since, or one that now points to
  /// another bucket (an object there is not one Dumpling wrote).
  Future<
    ({
      DestinationTableData destination,
      DestinationDriver driver,
      DestinationSettings settings,
    })?
  >
  _place(RunTableData run) async {
    final id = run.destinationId;
    final key = run.objectKey;
    if (id == null || key == null) return null;
    final destination = (await destinations.get(
      run.workspaceSlug,
      id,
    ))?.destination;
    if (destination == null) return null;
    final driver = DestinationDriver.drivers[destination.type]!;
    final settings = DestinationSettings.fromJson(
      destination.type,
      jsonDecode(destination.settings) as Map<String, dynamic>,
    )!;
    if (driver.location(settings, null, key) != run.location) return null;
    return (destination: destination, driver: driver, settings: settings);
  }

  Map<String, String> _secrets(DestinationTableData destination) =>
      secrets.decrypt(destination.id, destination.secretsEncrypted);
}
