import 'dart:convert';

import 'package:service/dumpling.dart';

class DestinationService {
  static const String idPrefix = 'dst_';

  final DestinationTableRepo repo;
  final ConfigTableRepo configs;
  final WorkspaceService workspaces;
  final RunTableRepo runs;
  final EventService events;
  final Secrets secrets;
  final AppDatabase db;

  DestinationService()
    : db = di.find(),
      events = di.find(),
      runs = di.find(),
      repo = di.find(),
      configs = di.find(),
      workspaces = di.find(),
      secrets = Secrets();

  Future<List<DestinationModel>> list(String workspace) async {
    await workspaces.get(workspace);
    return (await repo.getAll(workspace))
        .map(DestinationModel.fromRow)
        .toList();
  }

  /// Saves the order of every destination of the workspace, as [request] lists
  /// them; returns them in it.
  Future<List<DestinationModel>> reorder(
    String workspace,
    OrderRequest request,
  ) async {
    await workspaces.get(workspace);
    final saved = [
      for (final row in await repo.getAll(workspace)) row.destination.id,
    ];
    await repo.reorder(request.idsOf(saved));
    logger.info('Destinations reordered', fields: {'workspace': workspace});
    return list(workspace);
  }

  Future<DestinationModel> get(String workspace, String id) async =>
      DestinationModel.fromRow(await _row(workspace, id));

  Future<DestinationModel> create(
    String workspace,
    DestinationRequest request, {
    required Actor actor,
  }) async {
    await workspaces.get(workspace);
    final settings = request.settings!;
    final values = Secrets.require(settings.requiredSecrets, settings.secrets);

    final id = Secrets.newId(idPrefix);
    // The destination and its folders, or nothing
    await db.transaction(
      () => repo.insert(
        id: id,
        workspace: workspace,
        name: request.trimmedName,
        type: request.destinationType!,
        settings: jsonEncode(settings),
        secretsEncrypted: secrets.encrypt(id, values),
        folders: request.cleanFolders,
      ),
    );
    logger.info(
      'Destination created',
      fields: {'workspace': workspace, 'destination': id},
    );
    final destination = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.destination,
        id: id,
        name: destination.name,
        after: destination.toJson(),
        secrets: Changes.secretsBetween(const {}, values),
      ),
    );
    return destination;
  }

  /// Replaces the destination and its folders. A secret missing in [request]
  /// keeps the stored one, unless the type changes. A 409 when a config would
  /// lose where it writes: a folder removed, or the root once there are
  /// folders.
  Future<DestinationModel> update(
    String workspace,
    String id,
    DestinationRequest request, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final settings = request.settings!;
    final stored = _storedFor(row, request.destinationType, settings);
    final values = Secrets.require(settings.requiredSecrets, {
      ...stored,
      ...settings.secrets,
    });
    await _checkTargets(id, request.cleanFolders);

    await db.transaction(
      () => repo.update(
        id: id,
        name: request.trimmedName,
        type: request.destinationType!,
        settings: jsonEncode(settings),
        secretsEncrypted: secrets.encrypt(id, values),
        folders: request.cleanFolders,
        connectionChanged: DestinationTableRepo.connectionChanged(
          row,
          type: request.destinationType!,
          settings: jsonEncode(settings),
          secrets: (stored, values),
          folders: request.cleanFolders,
        ),
      ),
    );
    logger.info(
      'Destination updated',
      fields: {'workspace': workspace, 'destination': id},
    );
    final destination = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.destination,
        id: id,
        name: destination.name,
        before: DestinationModel.fromRow(row).toJson(),
        after: destination.toJson(),
        secrets: Changes.secretsBetween(
          secrets.decryptOrNone(id, row.destination.secretsEncrypted),
          values,
        ),
      ),
    );
    return destination;
  }

  /// A 409 while a config writes to it: delete or move those configs first.
  Future<void> delete(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final using = await configs.byDestination(id);
    if (using.isNotEmpty) {
      throw AppException(
        ErrorCode.destinationsInUse,
        intl.errors.destinations.inUse(configs: using.length),
      );
    }
    await repo.delete(id);
    logger.info(
      'Destination deleted',
      fields: {'workspace': workspace, 'destination': id},
    );
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.destination,
        id: id,
        name: row.destination.name,
        before: DestinationModel.fromRow(row).toJson(),
      ),
    );
  }

  /// Tests the connection of the form before it is saved, in its folders.
  /// With [destinationId] (editing a saved one) its stored secrets fill the
  /// missing ones.
  Future<ConnectionCheck> testUnsaved(
    String workspace,
    DestinationRequest request, {
    String? destinationId,
  }) async {
    await workspaces.get(workspace);
    final settings = request.settings!;
    final stored = destinationId == null
        ? const <String, String>{}
        : _storedFor(
            await _row(workspace, destinationId),
            request.destinationType,
            settings,
          );
    final values = Secrets.require(settings.requiredSecrets, {
      ...stored,
      ...settings.secrets,
    });
    final driver = _driver(request.destinationType!);
    return driver.testConnection(
      settings,
      values,
      request.cleanFolders,
      readKey: destinationId == null
          ? null
          : await _readKey(destinationId, driver, settings),
    );
  }

  /// The object of the newest backup written to [id], to check that it can
  /// be read: null without one, or when [settings] point to another bucket.
  Future<String?> _readKey(
    String id,
    DestinationDriver driver,
    DestinationSettings settings,
  ) async {
    final run = await runs.lastBackupOf(id);
    final key = run?.objectKey;
    return key != null && driver.location(settings, null, key) == run!.location
        ? key
        : null;
  }

  /// Tests the saved connection in its folders and keeps the result as its
  /// last check, and in the Activity.
  Future<ConnectionCheck> testSaved(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    final destination = row.destination;
    final settings = DestinationSettings.fromJson(
      destination.type,
      jsonDecode(destination.settings) as Map<String, dynamic>,
    )!;
    final driver = _driver(destination.type);
    ConnectionCheck check;
    try {
      check = await driver.testConnection(
        settings,
        secrets.decrypt(destination.id, destination.secretsEncrypted),
        [for (final folder in row.folders) folder.path],
        readKey: await _readKey(id, driver, settings),
      );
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
        SubjectType.destination,
        id: id,
        name: destination.name,
        check: check,
        previous: destination.lastCheck,
      ),
    );
    return check;
  }

  Future<DestinationRow> _row(String workspace, String id) async {
    await workspaces.get(workspace);
    final row = await repo.get(workspace, id);
    if (row == null) {
      throw AppException(
        ErrorCode.destinationsNotFound,
        intl.errors.destinations.notFound(id: id),
      );
    }
    return row;
  }

  /// A 409 naming the first place a config writes to that [folders] would
  /// remove (the root, `/`, once there are folders).
  Future<void> _checkTargets(String id, List<String> folders) async {
    for (final config in await configs.byDestination(id)) {
      final kept = folders.isEmpty
          ? config.folder == null
          : folders.contains(config.folder);
      if (!kept) {
        throw AppException(
          ErrorCode.destinationsFolderInUse,
          intl.errors.destinations.folderInUse(
            folder: config.folder ?? '/',
            config: config.name,
          ),
        );
      }
    }
  }

  /// The stored secrets of [row], if it is still of [type] and [settings]
  /// still go where it was saved for ([Secrets.storedFor]).
  Map<String, String> _storedFor(
    DestinationRow row,
    DestinationType? type,
    DestinationSettings settings,
  ) => row.destination.type == type
      ? secrets.storedFor(
          row.destination.id,
          row.destination.secretsEncrypted,
          saved: row.destination.settings,
          target: settings.target,
        )
      : const {};

  DestinationDriver _driver(DestinationType type) =>
      DestinationDriver.drivers[type]!;
}
