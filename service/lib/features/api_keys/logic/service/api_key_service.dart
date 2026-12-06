import 'dart:convert';

import 'package:service/dumpling.dart';

class ApiKeyService {
  final ApiKeyTableRepo repo;
  final ConfigTableRepo configs;
  final WorkspaceService workspaces;
  final EventService events;

  ApiKeyService()
    : repo = di.find(),
      configs = di.find(),
      workspaces = di.find(),
      events = di.find();

  /// A key used again within this time doesn't write its last use: one write
  /// a minute at most, however often a script calls.
  static const Duration touchEvery = Duration(minutes: 1);

  Future<List<ApiKeyModel>> list(String workspace) async {
    await workspaces.get(workspace);
    final last = await repo.lastRuns(workspace);
    return [
      for (final row in await repo.getAll(workspace))
        ApiKeyModel.fromRow(row, lastRun: last[row.id]),
    ];
  }

  /// The new key, with its whole text in `key`: the only time it is shown.
  Future<ApiKeyModel> create(
    String workspace,
    ApiKeyRequest request, {
    required Actor actor,
  }) async {
    await workspaces.get(workspace);
    final configIds = await _configIds(workspace, request);
    final id = Secrets.newId(ApiKeyToken.idPrefix);
    final secret = ApiKeyToken.newSecret();
    await repo.insert(
      id: id,
      workspace: workspace,
      name: request.trimmedName,
      secretHash: ApiKeyToken.hash(secret),
      permissions: jsonEncode(request.cleanPermissions),
      configIds: jsonEncode(configIds),
    );
    logger.info('API key created', fields: {'workspace': workspace, 'key': id});
    final row = (await repo.get(workspace, id))!;
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.apikey,
        id: id,
        name: row.name,
        after: ApiKeyModel.fromRow(row).toJson(),
      ),
    );
    return ApiKeyModel.fromRow(row, key: ApiKeyToken.of(id, secret));
  }

  Future<ApiKeyModel> update(
    String workspace,
    String id,
    ApiKeyRequest request, {
    required Actor actor,
  }) async {
    final before = await _row(workspace, id);
    final configIds = await _configIds(workspace, request);
    await repo.update(
      id,
      name: request.trimmedName,
      permissions: jsonEncode(request.cleanPermissions),
      configIds: jsonEncode(configIds),
    );
    logger.info('API key changed', fields: {'workspace': workspace, 'key': id});
    final row = (await repo.get(workspace, id))!;
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.apikey,
        id: id,
        name: row.name,
        before: ApiKeyModel.fromRow(before).toJson(),
        after: ApiKeyModel.fromRow(row).toJson(),
      ),
    );
    final last = await repo.lastRuns(workspace);
    return ApiKeyModel.fromRow(row, lastRun: last[id]);
  }

  /// Whatever uses it gets a 401 from the next request; its runs stay.
  Future<void> delete(
    String workspace,
    String id, {
    required Actor actor,
  }) async {
    final row = await _row(workspace, id);
    await repo.delete(id);
    logger.info('API key deleted', fields: {'workspace': workspace, 'key': id});
    await events.record(
      NewEvent.change(
        workspace,
        actor,
        SubjectType.apikey,
        id: id,
        name: row.name,
        before: ApiKeyModel.fromRow(row).toJson(),
      ),
    );
  }

  Future<List<ApiKeyModel>> reorder(
    String workspace,
    OrderRequest request,
  ) async {
    await workspaces.get(workspace);
    final saved = [for (final row in await repo.getAll(workspace)) row.id];
    await repo.reorder(request.idsOf(saved));
    logger.info('API keys reordered', fields: {'workspace': workspace});
    return list(workspace);
  }

  /// The key of [id] and [secret] when they match one, as who makes the
  /// request; null otherwise. The hashes compare in constant time.
  Future<(ApiKeyPrincipal, Set<String>)?> authenticate(
    String id,
    String secret,
  ) async {
    final row = await repo.byId(id);
    if (row == null ||
        !Secrets.sameText(ApiKeyToken.hash(secret), row.secretHash)) {
      return null;
    }
    final now = utcNow();
    final used = row.lastUsedAt;
    if (used == null || now.difference(used) >= touchEvery) {
      await repo.touch(id, now);
    }
    final model = ApiKeyModel.fromRow(row);
    final configIds = model.configIds;
    return (
      ApiKeyPrincipal(
        id: row.id,
        name: row.name,
        workspace: row.workspaceSlug,
        configs: configIds.isEmpty ? null : configIds.toSet(),
      ),
      // Never more than a key may have, whatever is stored
      model.permissions
          .where(Permissions.grantable.contains)
          .where(
            (p) => configIds.isEmpty || !Permissions.notLimitable.contains(p),
          )
          .toSet(),
    );
  }

  Future<ApiKeyTableData> _row(String workspace, String id) async {
    await workspaces.get(workspace);
    final row = await repo.get(workspace, id);
    if (row == null) {
      throw AppException(
        ErrorCode.apiKeysNotFound,
        intl.errors.apiKeys.notFound(id: id),
      );
    }
    return row;
  }

  /// The configs of [request], once checked they are of [workspace]: a 422
  /// on `config_ids` otherwise.
  Future<List<String>> _configIds(
    String workspace,
    ApiKeyRequest request,
  ) async {
    final ids = request.cleanConfigIds;
    if (ids.isEmpty) return ids;
    final saved = {for (final c in await configs.getAll(workspace)) c.id};
    (ConstraintValidatorContext()
          ..field('config_ids', ids).custom(
            (_) => saved.containsAll(ids)
                ? null
                : intl.errors.validations.unknownConfig,
            code: 'validations.unknownConfig',
          ))
        .throwOnFailure();
    return ids;
  }
}
