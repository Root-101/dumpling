import 'package:service/dumpling.dart';

class ConfigService {
  static const String idPrefix = 'cfg_';

  final ConfigTableRepo repo;
  final SourceTableRepo sources;
  final DestinationTableRepo destinations;
  final WorkspaceService workspaces;
  final RunTableRepo runs;
  final BackupEngine engine;
  final BackupStore store;
  final EventService events;

  ConfigService()
    : store = di.find(),
      events = di.find(),
      repo = di.find(),
      sources = di.find(),
      destinations = di.find(),
      workspaces = di.find(),
      runs = di.find(),
      engine = di.find();

  /// With [only], just those configs (an API key limited to them).
  Future<List<ConfigModel>> list(String workspace, {Set<String>? only}) async {
    await workspaces.get(workspace);
    final last = await runs.lastByConfig(workspace);
    return [
      for (final row in await repo.getAll(workspace))
        if (only == null || only.contains(row.id))
          ConfigModel.fromRow(row, lastRun: last[row.id]),
    ];
  }

  /// Saves the order of every config of the workspace, as [request] lists
  /// them; returns them in it.
  Future<List<ConfigModel>> reorder(
    String workspace,
    OrderRequest request,
  ) async {
    await workspaces.get(workspace);
    final saved = [for (final row in await repo.getAll(workspace)) row.id];
    await repo.reorder(request.idsOf(saved));
    logger.info('Configs reordered', fields: {'workspace': workspace});
    return list(workspace);
  }

  /// A config [only] doesn't reach is not found, as one that doesn't exist.
  Future<ConfigModel> get(
    String workspace,
    String id, {
    Set<String>? only,
  }) async {
    _reach(id, only);
    final row = await _row(workspace, id);
    final last = await runs.getAll(workspace, configId: id, limit: 1);
    return ConfigModel.fromRow(row, lastRun: last.firstOrNull);
  }

  /// How many backups the next run of [id] would delete with this retention
  /// (the one of the form, not saved yet).
  Future<int> nextDeletes(
    String workspace,
    String id, {
    int? keepLast,
    int? keepDays,
    Set<String>? only,
  }) async {
    (ConstraintValidatorContext()
          ..field('keep_last', keepLast).min(1).max(ConfigRequest.maxKeepLast)
          ..field('keep_days', keepDays).min(1).max(ConfigRequest.maxKeepDays))
        .throwOnFailure();
    _reach(id, only);
    return store.nextDeletes(
      await _row(workspace, id),
      keepLast: keepLast,
      keepDays: keepDays,
    );
  }

  Future<ConfigModel> create(
    String workspace,
    ConfigRequest request, {
    required Actor actor,
  }) async {
    final values = await _values(workspace, request);
    final id = Secrets.newId(idPrefix);
    await repo.insert(id: id, workspace: workspace, values: values);
    engine.schedule((await repo.get(workspace, id))!);
    logger.info(
      'Config created',
      fields: {'workspace': workspace, 'config': id},
    );
    final config = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.config,
        id: id,
        name: config.name,
        after: config.toJson(),
      ),
    );
    return config;
  }

  /// Replaces the config: a missing schedule, compression or object key goes
  /// back to the default of the workspace.
  Future<ConfigModel> update(
    String workspace,
    String id,
    ConfigRequest request, {
    Set<String>? only,
    required Actor actor,
  }) async {
    _reach(id, only);
    final row = await _row(workspace, id);
    await repo.update(id, await _values(workspace, request));
    // A new schedule, or none once disabled
    engine.schedule((await repo.get(workspace, id))!);
    logger.info(
      'Config updated',
      fields: {'workspace': workspace, 'config': id},
    );
    final config = await get(workspace, id);
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.config,
        id: id,
        name: config.name,
        before: ConfigModel.fromRow(row).toJson(),
        after: config.toJson(),
      ),
    );
    return config;
  }

  Future<void> delete(
    String workspace,
    String id, {
    Set<String>? only,
    required Actor actor,
  }) async {
    _reach(id, only);
    final row = await _row(workspace, id);
    engine.unschedule(id);
    await repo.delete(id);
    logger.info(
      'Config deleted',
      fields: {'workspace': workspace, 'config': id},
    );
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.config,
        id: id,
        name: row.name,
        before: ConfigModel.fromRow(row).toJson(),
      ),
    );
  }

  /// What [request] stores, once its source, destination and folder are known
  /// to be of [workspace] (a 422 naming the field otherwise).
  Future<ConfigValues> _values(String workspace, ConfigRequest request) async {
    final defaults = (await workspaces.get(workspace)).defaults;
    final source = await sources.get(workspace, request.sourceId!);
    final destination = await destinations.get(
      workspace,
      request.destinationId!,
    );
    final folder = request.cleanFolder;
    final folders = [
      for (final f
          in destination?.folders ?? const <DestinationFolderTableData>[])
        f.path,
    ];

    final context = ConstraintValidatorContext()
      ..field('source_id', request.sourceId).custom(
        (_) => source == null ? intl.errors.validations.unknownSource : null,
        code: 'validations.unknownSource',
      )
      ..field('destination_id', request.destinationId).custom(
        (_) => destination == null
            ? intl.errors.validations.unknownDestination
            : null,
        code: 'validations.unknownDestination',
      );
    if (destination != null) {
      // With folders, one of them; without, the root
      context
          .field('folder', folder)
          .custom((_) => ConfigRequest.folderError(folder, folders));
    }
    context.throwOnFailure();

    return request.values(
      defaults,
      sourceId: source!.id,
      destinationId: destination!.destination.id,
      folder: folder,
    );
  }

  Future<ConfigTableData> _row(String workspace, String id) async {
    await workspaces.get(workspace);
    final row = await repo.get(workspace, id);
    if (row == null) {
      throw AppException(
        ErrorCode.configsNotFound,
        intl.errors.configs.notFound(id: id),
      );
    }
    return row;
  }

  /// A config an API key limited to others ([only]) doesn't reach is not
  /// found, as one of another workspace.
  static void _reach(String id, Set<String>? only) {
    if (only != null && !only.contains(id)) {
      throw AppException(
        ErrorCode.configsNotFound,
        intl.errors.configs.notFound(id: id),
      );
    }
  }
}
