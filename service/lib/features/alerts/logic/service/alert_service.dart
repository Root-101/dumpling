import 'dart:async';
import 'dart:convert';

import 'package:service/dumpling.dart';

class AlertService {
  static const String idPrefix = 'alr_';

  /// Tries of the alert of a failed run, and the wait before the second
  /// (doubled for the third). A test is sent once: someone is waiting.
  static const int tries = 3;
  static Duration retryDelay = const Duration(seconds: 5);

  final AlertTableRepo repo;
  final WorkspaceService workspaces;
  final EventService events;
  final Secrets secrets;

  AlertService()
    : repo = di.find(),
      workspaces = di.find(),
      events = di.find(),
      secrets = Secrets();

  /// From now on every run of [events] ([BackupEngine.events]) that ends
  /// failed is sent to the enabled alerts of its workspace.
  void listenTo(Stream<RunEvent> events) {
    events.listen((event) {
      if (event.ended && event.run.status == RunStatus.failed) {
        unawaited(notifyFailed(event.run));
      }
    });
  }

  /// Sends [run] to every enabled alert of its workspace. Never throws: an
  /// alert that can't be sent is logged and recorded as its last send, and
  /// changes nothing of the run.
  Future<void> notifyFailed(RunTableData run) async {
    try {
      final rows = await repo.getAll(run.workspaceSlug);
      await Future.wait([
        for (final row in rows)
          if (row.enabled) _notify(row, run),
      ]);
    } catch (e, stackTrace) {
      logger.error(
        'Alerts of a failed run not sent',
        error: e,
        stackTrace: stackTrace,
        fields: {'workspace': run.workspaceSlug, 'run': run.id},
      );
    }
  }

  Future<void> _notify(AlertTableData row, RunTableData run) async {
    final fields = {
      'workspace': row.workspaceSlug,
      'alert': row.id,
      'run': run.id,
    };
    try {
      final settings = _settings(row);
      final send = await _send(
        row.type,
        settings,
        _decrypt(row),
        AlertContent.failedRun(settings, run),
        tries: tries,
      );
      await _record(row, send, Actor.run(run.id, run.configName), run: run);
      if (send.sent) {
        logger.info('Alert sent', fields: fields);
      } else {
        logger.warning(
          'Alert not sent',
          fields: {...fields, 'error': send.message},
        );
      }
    } catch (e, stackTrace) {
      // Its secrets don't decrypt (another SECRETS_ENCRYPTION_KEY)
      logger.error(
        'Alert not sent',
        error: e,
        stackTrace: stackTrace,
        fields: fields,
      );
    }
  }

  Future<List<AlertModel>> list(String workspace) async {
    await workspaces.get(workspace);
    final last = await events.lastSends(workspace);
    return [
      for (final row in await repo.getAll(workspace))
        AlertModel.fromRow(row, lastSend: last[row.id]),
    ];
  }

  /// Saves the order of every alert of the workspace, as [request] lists
  /// them; returns them in it.
  Future<List<AlertModel>> reorder(
    String workspace,
    OrderRequest request,
  ) async {
    await workspaces.get(workspace);
    final saved = [for (final row in await repo.getAll(workspace)) row.id];
    await repo.reorder(request.idsOf(saved));
    logger.info('Alerts reordered', fields: {'workspace': workspace});
    return list(workspace);
  }

  Future<AlertModel> get(String workspace, String id) async {
    final row = await _row(workspace, id);
    return AlertModel.fromRow(
      row,
      lastSend: (await events.lastSends(workspace))[id],
    );
  }

  /// Created enabled, unless it comes from an import that says otherwise.
  /// Recorded as done by [actor]; an import, without one, records itself.
  Future<AlertModel> create(
    String workspace,
    AlertRequest request, {
    bool enabled = true,
    Actor? actor,
  }) async {
    await workspaces.get(workspace);
    final settings = request.settings!;
    final values = Secrets.require(settings.requiredSecrets, settings.secrets);

    final id = Secrets.newId(idPrefix);
    await repo.insert(
      id: id,
      workspace: workspace,
      name: request.trimmedName,
      type: request.alertType!,
      settings: jsonEncode(settings.stored(values)),
      secretsEncrypted: secrets.encrypt(id, values),
      enabled: enabled,
    );
    logger.info('Alert created', fields: {'workspace': workspace, 'alert': id});
    final alert = await get(workspace, id);
    if (actor != null) {
      await events.record(
        NewEvent.change(
          workspace,
          actor,
          SubjectType.alert,
          id: id,
          name: alert.name,
          before: null,
          after: alert.toJson(),
          secrets: [for (final key in values.keys) 'settings.$key'],
        ),
      );
    }
    return alert;
  }

  /// Replaces the alert. A secret missing in [request] keeps the stored one,
  /// unless the type or where it goes changes ([Secrets.storedFor]).
  Future<AlertModel> update(
    String workspace,
    String id,
    AlertRequest request, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final before = AlertModel.fromRow(row).toJson();
    final stored = _decryptOrNone(row);
    final settings = request.settings!;
    final values = Secrets.require(settings.requiredSecrets, {
      ..._stored(row, request),
      ...settings.secrets,
    });

    await repo.update(
      id: id,
      name: request.trimmedName,
      type: request.alertType!,
      settings: jsonEncode(settings.stored(values)),
      secretsEncrypted: secrets.encrypt(id, values),
    );
    logger.info('Alert updated', fields: {'workspace': workspace, 'alert': id});
    final alert = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.alert,
        id: id,
        name: alert.name,
        before: before,
        after: alert.toJson(),
        secrets: Changes.secretsBetween(stored, values),
      ),
    );
    return alert;
  }

  Future<AlertModel> setEnabled(
    String workspace,
    String id,
    bool enabled, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    await repo.setEnabled(id, enabled);
    logger.info(
      enabled ? 'Alert enabled' : 'Alert disabled',
      fields: {'workspace': workspace, 'alert': id},
    );
    if (row.enabled != enabled) {
      await events.record(
        NewEvent(
          workspace: workspace,
          kind: EventKind.change,
          type: enabled ? 'alert.enabled' : 'alert.disabled',
          actor: actor,
          subjectType: SubjectType.alert,
          subjectId: id,
          subjectName: row.name,
        ),
      );
    }
    return get(workspace, id);
  }

  Future<void> delete(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    await repo.delete(id);
    logger.info('Alert deleted', fields: {'workspace': workspace, 'alert': id});
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.alert,
        id: id,
        name: row.name,
        before: AlertModel.fromRow(row).toJson(),
      ),
    );
  }

  /// Sends the test message with the settings of the form, before they are
  /// saved. With [alertId] (editing a saved alert) its stored secrets fill
  /// the missing ones, while it goes where it was saved for.
  Future<AlertSend> testUnsaved(
    String workspace,
    AlertRequest request, {
    String? alertId,
  }) async {
    await workspaces.get(workspace);
    final settings = request.settings!;
    final stored = alertId == null
        ? const <String, String>{}
        : _stored(await _row(workspace, alertId), request);
    final values = Secrets.require(settings.requiredSecrets, {
      ...stored,
      ...settings.secrets,
    });
    return _send(
      request.alertType!,
      settings,
      values,
      AlertContent.test(workspace),
    );
  }

  /// Sends the test message with the saved alert, enabled or not, and
  /// records the result as its last send.
  Future<AlertSend> testSaved(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final send = await _send(
      row.type,
      _settings(row),
      _decrypt(row),
      AlertContent.test(workspace),
    );
    await _record(row, send, actor);
    return send;
  }

  /// [send] of [row] in the Activity: where it went (the recipients, or the
  /// host of a webhook) and, after a failed [run], which one.
  Future<void> _record(
    AlertTableData row,
    AlertSend send,
    Actor actor, {
    RunTableData? run,
  }) {
    final settings = jsonDecode(row.settings) as Map<String, dynamic>;
    return events.record(
      NewEvent(
        workspace: row.workspaceSlug,
        kind: EventKind.alert,
        type: 'alert.sent',
        actor: actor,
        subjectType: SubjectType.alert,
        subjectId: row.id,
        subjectName: row.name,
        data: {
          'send': send.toJson(),
          'alert_type': row.type.name,
          'to': settings['to'] ?? settings['host'],
          if (run != null)
            'run': {
              'id': run.id,
              'config_id': run.configId,
              'config_name': run.configName,
            },
        },
      ),
    );
  }

  /// Never throws for a send that fails: it is the result.
  Future<AlertSend> _send(
    AlertType type,
    AlertSettings settings,
    Map<String, String> values,
    AlertContent content, {
    int tries = 1,
  }) async {
    final watch = Stopwatch()..start();
    AlertSend result({String? error}) => AlertSend(
      sent: error == null,
      message: error,
      test: content.data['event'] == 'test',
      durationMs: watch.elapsedMilliseconds,
      sentAt: utcNow(),
    );
    for (var attempt = 1; ; attempt++) {
      try {
        await AlertDriver.drivers[type]!.send(settings, values, content);
        return result();
      } on AlertException catch (e) {
        if (attempt == tries || !e.transient) return result(error: e.message);
        await Future<void>.delayed(retryDelay * attempt);
      }
    }
  }

  /// The stored secrets of [row] that [request] may reuse.
  Map<String, String> _stored(AlertTableData row, AlertRequest request) =>
      row.type == request.alertType
      ? secrets.storedFor(
          row.id,
          row.secretsEncrypted,
          saved: row.settings,
          target: request.settings!.target,
        )
      : const {};

  Future<AlertTableData> _row(String workspace, String id) async {
    await workspaces.get(workspace);
    final row = await repo.get(workspace, id);
    if (row == null) {
      throw AppException(
        ErrorCode.alertsNotFound,
        intl.errors.alerts.notFound(id: id),
      );
    }
    return row;
  }

  AlertSettings _settings(AlertTableData row) => AlertSettings.saved(
    row.type,
    jsonDecode(row.settings) as Map<String, dynamic>,
  );

  Map<String, String> _decrypt(AlertTableData row) =>
      secrets.decrypt(row.id, row.secretsEncrypted);

  Map<String, String> _decryptOrNone(AlertTableData row) =>
      secrets.decryptOrNone(row.id, row.secretsEncrypted);
}
