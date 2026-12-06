import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart' show pumpEventQueue;
import 'package:flutter/services.dart';

/// The fonts of the app instead of the test one, where a width matters
Future<void> loadAppFonts() async {
  for (final (family, files) in [
    (
      'DMSans',
      [
        'DMSans/DMSans-Regular',
        'DMSans/DMSans-Medium',
        'DMSans/DMSans-SemiBold',
        'DMSans/DMSans-Bold',
      ],
    ),
    ('JetBrainsMono', ['JetBrainsMono/JetBrainsMono-Regular']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
}

/// A workspace with sensible defaults; each test changes only what it checks
WorkspaceModel workspace(
  String slug, {
  String? name,
  int configs = 0,
  int destinations = 0,
  int failing = 0,
  int running = 0,
  DateTime? lastRunAt,
}) => WorkspaceModel(
  slug: slug,
  name: name ?? slug,
  description: 'About $slug',
  stats: WorkspaceStatsModel(
    sources: configs,
    destinations: destinations,
    configs: configs,
    failing: failing,
    running: running,
    lastRunAt: lastRunAt,
  ),
);

const sourceTypes = [
  SourceTypeModel(type: SourceTypes.postgres, enabled: true),
  SourceTypeModel(type: 'mysql', enabled: false),
];

const destinationTypes = [
  DestinationTypeModel(type: DestinationTypes.s3, enabled: true),
  DestinationTypeModel(type: 'gdrive', enabled: false),
];

/// A PostgreSQL source whose id, name and database are [id]
SourceModel source(String id, {ConnectionCheckModel? lastCheck}) => SourceModel(
  id: id,
  name: '$id-db',
  type: SourceTypes.postgres,
  postgres: PostgresSettingsModel(
    host: '$id.internal',
    port: 5432,
    database: id,
    username: 'dumpling_backup',
    dumpFormat: PostgresSettingsModel.custom,
  ),
  lastCheck: lastCheck,
);

/// An S3 destination whose id, name and bucket are [id]
DestinationModel destination(
  String id, {
  List<String> folders = const [],
  ConnectionCheckModel? lastCheck,
}) => DestinationModel(
  id: id,
  name: id,
  type: DestinationTypes.s3,
  s3: S3SettingsModel(
    endpoint: 'https://s3.us-east-1.amazonaws.com',
    region: 'us-east-1',
    bucket: id,
    accessKeyId: 'AKIA',
    pathStyle: false,
  ),
  folders: folders,
  lastCheck: lastCheck,
);

/// A backup of [sourceId] into [destinationId]
ConfigModel config(String sourceId, String destinationId, {String? folder}) =>
    ConfigModel(
      id: 'cfg_$sourceId',
      name: sourceId,
      sourceId: sourceId,
      destinationId: destinationId,
      folder: folder,
    );

ConnectionCheckModel check(CheckStatus status) => ConnectionCheckModel(
  status: status,
  checkedAt: DateTime.utc(2026, 10, 20),
  serverVersion: '16.4',
  message: status == CheckStatus.failed ? 'connection refused' : null,
);

/// The session every cubit reads its token from
AuthModel session() => AuthModel(accessToken: 'jwt', expireAt: DateTime(2100));

/// An error as the repos throw it (already converted)
GlobalException apiError([String message = 'boom']) =>
    GlobalException(type: GlobalExceptionType.general, message: message);

/// A canvas node of a PostgreSQL source whose id and database are [id]
SourceNode sourceNode(String id, [Offset pos = Offset.zero]) => SourceNode(
  id: id,
  name: '$id-db',
  type: SourceTypes.postgres,
  settings: {
    'host': '$id.internal',
    'port': 5432,
    'database': id,
    'username': 'dumpling_backup',
    'dump_format': PostgresSettingsModel.custom,
  },
  pos: pos,
);

/// A canvas node of an S3 destination whose id, name and bucket are [id]
DestinationNode destinationNode(
  String id, {
  List<String> folders = const [],
  Offset pos = Offset.zero,
}) => DestinationNode(
  id: id,
  name: id,
  type: DestinationTypes.s3,
  settings: {
    'endpoint': 'https://s3.us-east-1.amazonaws.com',
    'region': 'us-east-1',
    'bucket': id,
    'access_key_id': 'AKIA',
    'path_style': false,
  },
  folders: folders,
  pos: pos,
);

/// Three complete flows: orders → j1 → bb/orders, users → j2 → bb/users and
/// media → j3 → the root of ca. Off the canvas: the source billing and the
/// destination br
CanvasModel demoCanvas() => CanvasModel(
  sources: [
    sourceNode('orders', const Offset(40, 130)),
    sourceNode('users', const Offset(40, 300)),
    sourceNode('media', const Offset(40, 470)),
  ],
  sourcePool: [sourceNode('billing')],
  destinations: [
    destinationNode(
      'bb',
      folders: ['orders', 'users'],
      pos: const Offset(760, 88),
    ),
    destinationNode('ca', pos: const Offset(760, 484)),
  ],
  destinationPool: [destinationNode('br')],
  configs: const [
    BackupConfig(
      id: 'j1',
      sourceId: 'orders',
      destinationId: 'bb',
      folderId: 'orders',
      pos: Offset(380, 98),
      name: 'Nightly full',
      schedule: '0 2 * * *',
      compression: 'gzip',
      objectKey: '{yyyy}/{MM}/{dd}',
    ),
    BackupConfig(
      id: 'j2',
      sourceId: 'users',
      destinationId: 'bb',
      folderId: 'users',
      pos: Offset(380, 268),
      name: 'Nightly',
      schedule: '30 2 * * *',
      compression: 'gzip',
      objectKey: '{yyyy}-{MM}-{dd}',
    ),
    BackupConfig(
      id: 'j3',
      sourceId: 'media',
      destinationId: 'ca',
      folderId: null,
      pos: Offset(380, 438),
      name: 'Weekly archive',
      schedule: '0 3 * * 0',
      compression: 'none',
      objectKey: '{db}/{yyyy}-{MM}-{dd}',
    ),
  ],
);

/// A run of the backup [config] that started on 20/Oct 02:14 UTC; [log]
/// makes it the detail. [size] and [expected]: one followed live
RunModel run(
  String id, {
  String? configId,
  int? size,
  int? expected,
  String config = 'Nightly orders',
  RunStatus status = RunStatus.success,
  String sourceType = 'postgres',
  String destinationType = 's3',
  String trigger = 'schedule',
  String? label,
  String? keyName,
  List<String>? log,
}) {
  final started = DateTime.utc(2026, 10, 20, 2, 14);
  return RunModel(
    id: id,
    configId: configId ?? 'cfg_$id',
    configName: config,
    sourceName: 'orders-db',
    sourceType: sourceType,
    destinationName: 'bucket',
    destinationType: destinationType,
    trigger: trigger,
    label: label,
    keyName: keyName,
    status: status,
    startedAt: started,
    finishedAt: status == RunStatus.running || status == RunStatus.queued
        ? null
        : started.add(const Duration(minutes: 3, seconds: 5)),
    sizeBytes: size ?? (status == RunStatus.success ? 5 * 1024 * 1024 : null),
    expectedBytes: expected,
    location: 's3://bucket/orders/$id.dump.gz',
    error: status == RunStatus.failed ? 'pg_dump: connection refused' : null,
    log: log == null ? null : [for (final m in log) RunLogLine(started, m)],
  );
}

/// [run] changed in the workspace followed live: what [LiveRunsCubit] fires
/// on the bus, already delivered
Future<void> fireLive(RunModel run, {DateTime? nextRun}) async {
  GlobalEventBus().fire(
    LiveRunsChangedState(
      'production',
      RunEvent(now: DateTime.utc(2026, 10, 21), run: run, nextRun: nextRun),
    ),
  );
  await pumpEventQueue();
}

/// [demoCanvas] as the Backups screen sees it: j1 healthy, runs next on
/// 21/Oct 02:00; j2 failing, on 21/Oct 02:30; j3 paused, never ran
CanvasModel backupCanvas() {
  final canvas = demoCanvas();
  final started = DateTime.utc(2026, 10, 20, 2, 14);
  BackupConfig with_(
    BackupConfig c, {
    LastRun? last,
    DateTime? next,
    bool enabled = true,
  }) => BackupConfig(
    id: c.id,
    sourceId: c.sourceId,
    destinationId: c.destinationId,
    folderId: c.folderId,
    pos: c.pos,
    name: c.name,
    schedule: c.schedule,
    compression: c.compression,
    objectKey: c.objectKey,
    enabled: enabled,
    nextRun: next,
    lastRun: last,
  );
  final [j1, j2, j3] = canvas.configs;
  return CanvasModel(
    sources: canvas.sources,
    sourcePool: canvas.sourcePool,
    destinations: canvas.destinations,
    destinationPool: canvas.destinationPool,
    configs: [
      with_(
        j1,
        last: LastRun(
          id: 'r1',
          status: RunStatus.success,
          startedAt: started,
          sizeBytes: 5 * 1024 * 1024,
        ),
        next: DateTime.utc(2026, 10, 21, 2),
      ),
      with_(
        j2,
        last: LastRun(
          id: 'r2',
          status: RunStatus.failed,
          startedAt: started.add(const Duration(minutes: 20)),
          error: 'pg_dump: connection refused',
        ),
        next: DateTime.utc(2026, 10, 21, 2, 30),
      ),
      with_(j3, enabled: false),
    ],
  );
}

/// An event of the Activity: a change of a source by the admin unless said
/// otherwise; a check connected, an alert sent
ActivityEvent activityEvent(
  String id, {
  String kind = EventKinds.change,
  String? type,
  String subject = 'src_1',
  String subjectType = 'source',
  String subjectName = 'orders-db',
  String actorKind = ActorKinds.admin,
  String actorName = 'admin',
  String? actorId,
  Map<String, dynamic>? data,
  DateTime? at,
}) => ActivityEvent.fromJson({
  'id': id,
  'kind': kind,
  'type':
      type ??
      switch (kind) {
        EventKinds.check => '$subjectType.checked',
        EventKinds.alert => 'alert.sent',
        EventKinds.retention => 'retention.deleted',
        _ => '$subjectType.updated',
      },
  'actor': {'kind': actorKind, 'id': actorId, 'name': actorName},
  'subject': {'type': subjectType, 'id': subject, 'name': subjectName},
  'data':
      data ??
      switch (kind) {
        EventKinds.check => {
          'check': {
            'status': 'connected',
            'server_version': '16.4',
            'tool_version': 'pg_dump 18.0',
            'duration_ms': 212,
            'checked_at': '2026-10-20T14:16:00.000Z',
          },
          'previous': null,
        },
        EventKinds.alert => {
          'send': {
            'status': 'sent',
            'test': false,
            'duration_ms': 80,
            'sent_at': '2026-10-20T13:00:00.000Z',
          },
          'to': 'hooks.slack.com',
          'run': {'id': 'r1', 'config_id': 'c1', 'config_name': 'Hourly'},
        },
        _ => {
          'changes': [
            {
              'field': 'settings.host',
              'before': 'a.internal',
              'after': 'b.internal',
            },
            {'field': 'settings.password', 'secret': true},
          ],
        },
      },
  'created_at': (at ?? DateTime.utc(2026, 10, 20, 14, 16)).toIso8601String(),
});
