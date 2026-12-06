import 'package:service/dumpling.dart';

class WorkspaceService {
  /// Characters of a slug before its `-2`, `-3`… suffix.
  static const int maxSlugLength = 48;

  final WorkspaceTableRepo repo;
  final ConfigTableRepo configs;

  WorkspaceService() : repo = di.find(), configs = di.find();

  /// Found when used: the events find this service.
  EventService get _events => di.find();

  Future<List<WorkspaceModel>> list() async {
    final stats = await repo.stats();
    return [
      for (final row in await repo.getAll())
        WorkspaceModel.fromRow(row, stats: stats[row.slug]),
    ];
  }

  Future<WorkspaceModel> get(String slug) async {
    final row = await repo.get(slug);
    if (row == null) {
      throw AppException(
        ErrorCode.workspacesNotFound,
        intl.errors.workspaces.notFound(slug: slug),
      );
    }
    return WorkspaceModel.fromRow(row);
  }

  Future<WorkspaceModel> create(WorkspaceRequest request) async {
    final slug = await _freeSlug(slugOf(request.trimmedName));
    await repo.insert(slug: slug, values: request.values);
    logger.info('Workspace created', fields: {'workspace': slug});
    return get(slug);
  }

  /// Replaces its data; the slug stays.
  Future<WorkspaceModel> update(
    String slug,
    WorkspaceRequest request, {
    required Actor actor,
  }) async {
    final before = await get(slug);
    await repo.update(slug: slug, values: request.values);
    logger.info('Workspace updated', fields: {'workspace': slug});
    final after = await get(slug);
    await _events.record(
      NewEvent.change(
        slug,
        actor,
        SubjectType.workspace,
        id: slug,
        name: after.name,
        before: before.toJson(),
        after: after.toJson(),
      ),
    );
    return after;
  }

  /// Deletes the workspace with everything in it. The backup files already in
  /// the buckets stay where they are.
  Future<void> delete(String slug) async {
    await get(slug);
    // The cascade deletes the configs; their tasks go with them
    final ids = [for (final c in await configs.getAll(slug)) c.id];
    await repo.delete(slug);
    ids.forEach(di.find<BackupEngine>().unschedule);
    logger.info('Workspace deleted', fields: {'workspace': slug});
  }

  /// [base], or `base-2`, `base-3`… when it is taken.
  Future<String> _freeSlug(String base) async {
    final taken = await repo.slugsStartingWith(base);
    if (!taken.contains(base)) return base;
    var n = 2;
    while (taken.contains('$base-$n')) {
      n++;
    }
    return '$base-$n';
  }

  static const Map<String, String> _accents = {
    'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', //
    'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', //
    'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', //
    'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o', //
    'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', //
    'ñ': 'n', 'ç': 'c',
  };

  /// `Staging EU · Ñandú` → `staging-eu-nandu`: lowercase letters, digits and
  /// single hyphens; `workspace` when nothing is left.
  static String slugOf(String name) {
    final lower = name.toLowerCase().split('').map((c) => _accents[c] ?? c);
    var slug = lower
        .join()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length > maxSlugLength) {
      slug = slug.substring(0, maxSlugLength).replaceAll(RegExp(r'-+$'), '');
    }
    return slug.isEmpty ? 'workspace' : slug;
  }
}
