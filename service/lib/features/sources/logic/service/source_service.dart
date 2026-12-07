import 'dart:convert';

import 'package:service/dumpling.dart';

class SourceService {
  static const String idPrefix = 'src_';

  final SourceTableRepo repo;
  final ConfigTableRepo configs;
  final WorkspaceService workspaces;
  final EventService events;
  final Secrets secrets;

  SourceService()
    : repo = di.find(),
      configs = di.find(),
      workspaces = di.find(),
      events = di.find(),
      secrets = Secrets();

  Future<List<SourceModel>> list(String workspace) async {
    await workspaces.get(workspace);
    return (await repo.getAll(workspace)).map(SourceModel.fromRow).toList();
  }

  /// Saves the order of every source of the workspace, as [request] lists
  /// them; returns them in it.
  Future<List<SourceModel>> reorder(
    String workspace,
    OrderRequest request,
  ) async {
    await workspaces.get(workspace);
    final saved = [for (final row in await repo.getAll(workspace)) row.id];
    await repo.reorder(request.idsOf(saved));
    logger.info('Sources reordered', fields: {'workspace': workspace});
    return list(workspace);
  }

  Future<SourceModel> get(String workspace, String id) async =>
      SourceModel.fromRow(await _row(workspace, id));

  Future<SourceModel> create(
    String workspace,
    SourceRequest request, {
    required Actor actor,
  }) async {
    await workspaces.get(workspace);
    final settings = request.settings!;
    final values = Secrets.require(settings.requiredSecrets, settings.secrets);

    final id = Secrets.newId(idPrefix);
    await repo.insert(
      id: id,
      workspace: workspace,
      name: request.trimmedName,
      type: request.sourceType!,
      settings: jsonEncode(settings),
      secretsEncrypted: secrets.encrypt(id, values),
    );
    logger.info(
      'Source created',
      fields: {'workspace': workspace, 'source': id},
    );
    final source = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.source,
        id: id,
        name: source.name,
        after: source.toJson(),
        secrets: Changes.secretsBetween(const {}, values),
      ),
    );
    return source;
  }

  /// Replaces the source. A secret missing in [request] keeps the stored one,
  /// unless the type or where it connects changes ([Secrets.storedFor]).
  Future<SourceModel> update(
    String workspace,
    String id,
    SourceRequest request, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final settings = request.settings!;
    final stored = row.type == request.sourceType
        ? secrets.storedFor(
            row.id,
            row.secretsEncrypted,
            saved: row.settings,
            target: settings.target,
          )
        : const <String, String>{};
    final values = Secrets.require(settings.requiredSecrets, {
      ...stored,
      ...settings.secrets,
    });

    await repo.update(
      id: id,
      name: request.trimmedName,
      type: request.sourceType!,
      settings: jsonEncode(settings),
      secretsEncrypted: secrets.encrypt(id, values),
      connectionChanged:
          row.type != request.sourceType ||
          row.settings != jsonEncode(settings) ||
          !Secrets.same(stored, values),
    );
    logger.info(
      'Source updated',
      fields: {'workspace': workspace, 'source': id},
    );
    final source = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.source,
        id: id,
        name: source.name,
        before: SourceModel.fromRow(row).toJson(),
        after: source.toJson(),
        secrets: Changes.secretsBetween(
          secrets.decryptOrNone(id, row.secretsEncrypted),
          values,
        ),
      ),
    );
    return source;
  }

  /// A 409 while a config dumps it: delete or move those configs first.
  Future<void> delete(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final using = await configs.bySource(id);
    if (using.isNotEmpty) {
      throw AppException(
        ErrorCode.sourcesInUse,
        intl.errors.sources.inUse(configs: using.length),
      );
    }
    await repo.delete(id);
    logger.info(
      'Source deleted',
      fields: {'workspace': workspace, 'source': id},
    );
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.source,
        id: id,
        name: row.name,
        before: SourceModel.fromRow(row).toJson(),
      ),
    );
  }

  /// Tests the connection of the form before it is saved. With [sourceId]
  /// (editing a saved source) its stored secrets fill the missing ones, while
  /// it connects where it was saved for.
  Future<ConnectionCheck> testUnsaved(
    String workspace,
    SourceRequest request, {
    String? sourceId,
  }) async {
    await workspaces.get(workspace);
    final settings = request.settings!;
    var stored = const <String, String>{};
    if (sourceId != null) {
      final row = await _row(workspace, sourceId);
      if (row.type == request.sourceType) {
        stored = secrets.storedFor(
          row.id,
          row.secretsEncrypted,
          saved: row.settings,
          target: settings.target,
        );
      }
    }
    final values = Secrets.require(settings.requiredSecrets, {
      ...stored,
      ...settings.secrets,
    });
    return _driver(request.sourceType!).testConnection(settings, values);
  }

  /// Tests the saved connection and keeps the result as its last check, and
  /// in the Activity.
  Future<ConnectionCheck> testSaved(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final settings = SourceSettings.fromJson(
      row.type,
      jsonDecode(row.settings) as Map<String, dynamic>,
    )!;
    ConnectionCheck check;
    try {
      check = await _driver(row.type).testConnection(settings, _decrypt(row));
    } on SecretsUnreadable {
      // a test that failed, with why: not a 500
      check = ConnectionCheck(
        status: CheckStatus.failed,
        message: intl.errors.secretsUnreadable,
        durationMs: 0,
        checkedAt: utcNow(),
      );
    }
    await repo.updateLastCheck(id: id, lastCheck: jsonEncode(check));
    await events.record(
      NewEvent.check(
        workspace,
        actor,
        SubjectType.source,
        id: id,
        name: row.name,
        check: check,
        previous: row.lastCheck,
      ),
    );
    return check;
  }

  Future<SourceTableData> _row(String workspace, String id) async {
    await workspaces.get(workspace);
    final row = await repo.get(workspace, id);
    if (row == null) {
      throw AppException(
        ErrorCode.sourcesNotFound,
        intl.errors.sources.notFound(id: id),
      );
    }
    return row;
  }

  SourceDriver _driver(SourceType type) => SourceDriver.drivers[type]!;

  Map<String, String> _decrypt(SourceTableData row) =>
      secrets.decrypt(row.id, row.secretsEncrypted);
}
