import 'package:service/dumpling.dart';

/// Export and import of workspaces ([TransferFile]): how they move to another
/// Dumpling.
class TransferService {
  final WorkspaceService workspaces;
  final WorkspaceTableRepo workspaceRepo;
  final CanvasService canvas;
  final SourceTableRepo sources;
  final DestinationTableRepo destinations;
  final RunTableRepo runs;
  final AlertTableRepo alertRepo;
  final AlertService alerts;
  final EventService events;
  final Secrets secrets;

  TransferService()
    : workspaces = di.find(),
      workspaceRepo = di.find(),
      canvas = di.find(),
      sources = di.find(),
      destinations = di.find(),
      runs = di.find(),
      alertRepo = di.find(),
      alerts = di.find(),
      events = di.find(),
      secrets = Secrets();

  /// [slug], or every workspace when null.
  Future<Map<String, Object?>> export({String? slug}) async {
    final now = utcNow();
    final list = slug == null
        ? await workspaces.list()
        : [await workspaces.get(slug)];
    final alertRows = {
      for (final w in list) w.slug: await alertRepo.getAll(w.slug),
    };
    return TransferFile.toJson(exportedAt: now, [
      for (final w in list)
        TransferWorkspace(
          workspace: w,
          canvas: await canvas.get(w.slug),
          secrets: {
            for (final s in await sources.getAll(w.slug))
              s.id: s.secretsEncrypted,
            for (final d in await destinations.getAll(w.slug))
              d.destination.id: d.destination.secretsEncrypted,
            for (final a in alertRows[w.slug]!) a.id: a.secretsEncrypted,
          },
          alerts: alertRows[w.slug]!,
          runs: await runs.finishedSince(
            w.slug,
            now.subtract(TransferFile.runsSince),
          ),
        ),
    ]);
  }

  /// Adds the workspaces of [request], all or none: everything is checked
  /// before the first one is written, and a failure deletes the ones already
  /// added. A name already taken gets the first free `Name (2)`. Every node
  /// and run gets a new id, so the same file can be imported twice. Each
  /// workspace records one event, by [actor]: the import, not what it holds.
  Future<List<WorkspaceModel>> import(
    ImportRequest request, {
    required Actor actor,
  }) async {
    final prepared = [
      for (final (i, w) in request.workspaces.indexed) _prepare(i, w),
    ];

    final taken = {for (final w in await workspaceRepo.getAll()) w.name};
    final created = <String>[];
    final counts = <String, Map<String, int>>{};
    try {
      for (final (w, canvasRequest, alertRequests) in prepared) {
        final name = _freeName(w.workspace.trimmedName, taken);
        taken.add(name);
        final workspace = await workspaces.create(
          WorkspaceRequest(
            name: name,
            description: w.workspace.description,
            color: w.workspace.color,
            defaultSchedule: w.workspace.defaultSchedule,
            defaultCompression: w.workspace.defaultCompression,
            defaultObjectKey: w.workspace.defaultObjectKey,
          ),
        );
        created.add(workspace.slug);
        final saved = await canvas.save(workspace.slug, canvasRequest);
        for (final run in w.runs) {
          await runs.insert(
            id: Secrets.newId('run_'),
            workspace: workspace.slug,
            configId: saved.ids[_newId(run.configId)],
            configName: run.configName,
            sourceName: run.sourceName,
            sourceType: run.sourceType,
            destinationName: run.destinationName,
            destinationType: run.destinationType,
            trigger: run.trigger,
            status: run.status,
            label: run.label,
            keyName: run.keyName,
            location: run.location,
            sizeBytes: run.sizeBytes,
            error: run.error,
            log: run.log,
            startedAt: run.startedAt,
            finishedAt: run.finishedAt,
            durationMs: run.durationMs,
            destinationId: saved.ids[_newId(run.destinationId)],
            objectKey: run.objectKey,
            deletedAt: run.deletedAt,
            missingAt: run.missingAt,
          );
        }
        for (final (alert, enabled) in alertRequests) {
          await alerts.create(workspace.slug, alert, enabled: enabled);
        }
        counts[workspace.slug] = {
          'sources': canvasRequest.sources.length,
          'destinations': canvasRequest.destinations.length,
          'configs': canvasRequest.configs.length,
          'alerts': alertRequests.length,
          'runs': w.runs.length,
        };
      }
    } catch (_) {
      for (final slug in created) {
        await workspaces.delete(slug);
      }
      rethrow;
    }
    logger.info('Workspaces imported', fields: {'workspaces': created});
    final imported = [for (final slug in created) await workspaces.get(slug)];
    for (final workspace in imported) {
      await events.record(
        NewEvent(
          workspace: workspace.slug,
          kind: EventKind.change,
          type: 'workspace.imported',
          actor: actor,
          subjectType: SubjectType.workspace,
          subjectId: workspace.slug,
          subjectName: workspace.name,
          data: counts[workspace.slug]!,
        ),
      );
    }
    return imported;
  }

  /// The alerts of [w] as requests, and the canvas of [w] as a save of new nodes (`new_` and the id in the file),
  /// its secrets decrypted into the settings; a 422 if it isn't valid or the
  /// secrets don't decrypt with this `SECRETS_ENCRYPTION_KEY`.
  (ImportedWorkspace, CanvasRequest, List<(AlertRequest, bool)>) _prepare(
    int i,
    ImportedWorkspace w,
  ) {
    final prefix = 'workspaces[$i]';
    final context = ConstraintValidatorContext();

    List<Map<String, dynamic>> nodes(String name) => [
      for (final node in (w.canvas[name] as List<Object?>? ?? const []))
        if (node is Map<String, dynamic>) node,
    ];

    Map<String, dynamic> withSecrets(String name, Map<String, dynamic> node) {
      final id = node['id'];
      final stored = w.secrets[id];
      var plain = const <String, String>{};
      if (id is String && stored != null) {
        try {
          plain = secrets.decrypt(id, stored);
        } on Object {
          context
              .field('$prefix.secrets.$id', id)
              .custom(
                (_) => intl.errors.transfer.secrets,
                code: 'transfer.secrets',
              );
        }
      }
      final settings = node['settings'];
      return {
        ...node,
        'id': _newId(id),
        'settings': {
          if (settings is Map<String, dynamic>) ...settings,
          ...plain,
        },
      };
    }

    final request = CanvasRequest.fromJson({
      'sources': [for (final s in nodes('sources')) withSecrets('sources', s)],
      'destinations': [
        for (final d in nodes('destinations')) withSecrets('destinations', d),
      ],
      'configs': [
        for (final c in nodes('configs'))
          {
            ...c,
            'id': _newId(c['id']),
            'source_id': _newId(c['source_id']),
            'destination_id': _newId(c['destination_id']),
          },
      ],
    });
    context.merge(request.validate(), prefix: '$prefix.canvas');
    final alertRequests = [
      for (final (n, alert) in w.alerts.indexed)
        () {
          final request = AlertRequest.fromJson(withSecrets('alerts', alert));
          context.merge(request.validate(), prefix: '$prefix.alerts[$n]');
          return (request, alert['enabled'] != false);
        }(),
    ];
    context.throwOnFailure();
    return (w, request, alertRequests);
  }

  /// The id a node of the file has in the save that imports it.
  static String? _newId(Object? id) =>
      id is String ? '${CanvasNode.newPrefix}$id' : null;

  /// [name], or `name (2)`, `name (3)`… when it is taken, within the length
  /// of a name.
  static String _freeName(String name, Set<String> taken) {
    if (!taken.contains(name)) return name;
    for (var n = 2; ; n++) {
      final suffix = ' ($n)';
      final base = name.length + suffix.length > WorkspaceRequest.maxNameLength
          ? name.substring(0, WorkspaceRequest.maxNameLength - suffix.length)
          : name;
      final candidate = '${base.trimRight()}$suffix';
      if (!taken.contains(candidate)) return candidate;
    }
  }
}
