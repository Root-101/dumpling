import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockRepo extends Mock implements RunsRepo {}

class _MockAuth extends Mock implements AuthCubit {}

void main() {
  Map<String, dynamic> json({String? backup, String? deletedAt}) => {
    'id': 'r1',
    'config_id': 'c1',
    'config_name': 'Nightly',
    'source_name': 'shop',
    'source_type': 'postgres',
    'destination_name': 'feather',
    'destination_type': 's3',
    'trigger': 'schedule',
    'status': 'success',
    'started_at': '2026-10-20T02:14:00.000Z',
    'deleted_at': deletedAt,
    'backup': ?backup,
  };

  test('A run says what can be done with its backup', () {
    RunModel of(String? backup, {String? deletedAt}) =>
        RunModel.fromJson(json(backup: backup, deletedAt: deletedAt));

    expect(of('available').notDownloadable, isNull);
    // the list has no state: nothing to say
    expect(of(null).notDownloadable, isNull);
    expect(
      of('deleted', deletedAt: '2026-10-21T04:07:00.000Z').notDownloadable,
      'Deleted by retention on 21/Oct 04:07 AM UTC',
    );
    expect(of('replaced').notDownloadable, contains('Replaced'));
    expect(
      of('missing').notDownloadable,
      contains('No longer in the destination'),
    );
    expect(of('old').notDownloadable, contains('before backups could'));
    expect(of('destination_changed').notDownloadable, contains('destination'));
    expect(
      of('read_denied').notDownloadable,
      "feather can't read objects: s3:GetObject denied",
    );
    // one a newer service adds: no download, and no reason made up
    expect(of('frozen').backup, isNull);
  });

  test('A destination check carries what its key may do', () {
    ConnectionCheckModel of(Map<String, dynamic>? permissions) =>
        ConnectionCheckResponse.fromJson({
          'status': 'connected',
          'duration_ms': 3,
          'checked_at': '2026-10-20T02:14:00.000Z',
          'permissions': permissions,
        }).toModel();

    final check = of({
      'write': 'allowed',
      'delete': 'denied',
      'read': 'unknown',
    });
    expect(check.canDelete, CheckPermission.denied);
    expect(check.canRead, CheckPermission.unknown);
    // a source, or a check of before they were tested
    expect(of(null).canDelete, isNull);
    expect(of({'delete': 'perhaps'}).canDelete, CheckPermission.unknown);
  });

  test('The checks of a destination test, as its box lists them', () {
    List<TestCheckState> states(
      ConnectionCheckModel? check, {
      bool testing = false,
    }) => [
      for (final c in DestinationPermissions.checks(check, testing: testing))
        c.state,
    ];
    ConnectionCheckModel check(
      CheckStatus status, {
      CheckPermission? canDelete,
      CheckPermission? canRead,
    }) => ConnectionCheckModel(
      status: status,
      checkedAt: DateTime.utc(2026, 10, 20),
      canDelete: canDelete,
      canRead: canRead,
    );
    const pending = TestCheckState.pending;

    expect(states(null), [pending, pending, pending]);
    expect(states(null, testing: true), [
      TestCheckState.running,
      pending,
      pending,
    ]);
    expect(states(check(CheckStatus.failed)), [
      TestCheckState.failed,
      pending,
      pending,
    ]);
    // write, read, delete: reading waits for a first backup
    final connected = check(
      CheckStatus.connected,
      canDelete: CheckPermission.denied,
      canRead: CheckPermission.unknown,
    );
    expect(states(connected), [
      TestCheckState.ok,
      pending,
      TestCheckState.failed,
    ]);
    expect(
      DestinationPermissions.checks(connected, testing: false)[1].detail,
      'checked once a backup has been written here',
    );
  });

  group('download', () {
    late _MockRepo repo;
    late RunsCubit cubit;

    setUp(() {
      repo = _MockRepo();
      final auth = _MockAuth();
      when(() => auth.auth).thenReturn(session());
      when(() => repo.list(workspace: 'production', token: 'jwt'))
          .thenAnswer((_) async => [run('r1')]);
      when(() => repo.get(workspace: 'production', id: 'r1', token: 'jwt'))
          .thenAnswer((_) async => run('r1', log: const []));
      cubit = RunsCubit(auth: auth, repo: repo);
      addTearDown(cubit.close);
    });

    test('opens the link the service gives', () async {
      when(
        () =>
            repo.downloadLink(workspace: 'production', id: 'r1', token: 'jwt'),
      ).thenAnswer((_) async => 'http://dumpling/api/downloads/dl_x');
      await cubit.load('production');
      expect(await cubit.download(run('r1')), isNull);
      verifyNever(
        () => repo.get(workspace: 'production', id: 'r1', token: 'jwt'),
      );
    });

    test('says why it could not, and asks for the run again', () async {
      when(
        () =>
            repo.downloadLink(workspace: 'production', id: 'r1', token: 'jwt'),
      ).thenThrow(
        apiError('The backup of this run can no longer be downloaded.'),
      );
      await cubit.load('production');
      expect(
        await cubit.download(run('r1')),
        'The backup of this run can no longer be downloaded.',
      );
      verify(() => repo.get(workspace: 'production', id: 'r1', token: 'jwt'))
          .called(1);
    });
  });

  testWidgets('The marks of a retention and of a deleted backup', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              DeletedTag(
                RunModel.fromJson(
                  json(
                    backup: 'deleted',
                    deletedAt: '2026-10-21T04:07:00.000Z',
                  ),
                ),
              ),
              const RetentionMark(
                BackupConfig(
                  id: 'c',
                  sourceId: null,
                  destinationId: null,
                  folderId: null,
                  pos: Offset.zero,
                  name: 'c',
                  keepLast: 7,
                  keepDays: 30,
                ),
              ),
              // one denied, one not checked yet: 1 of 3, and which on hover
              DestinationChecksTag(
                ConnectionCheckModel(
                  status: CheckStatus.connected,
                  checkedAt: DateTime.utc(2026, 10, 20),
                  canDelete: CheckPermission.denied,
                  canRead: CheckPermission.unknown,
                ),
              ),
              // nothing to count for one that did not connect
              DestinationChecksTag(
                ConnectionCheckModel(
                  status: CheckStatus.failed,
                  checkedAt: DateTime.utc(2026, 10, 20),
                ),
              ),
              DestinationPermissions(
                ConnectionCheckModel(
                  status: CheckStatus.connected,
                  checkedAt: DateTime.utc(2026, 10, 20),
                  canDelete: CheckPermission.denied,
                  canRead: CheckPermission.unknown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Deleted'), findsOneWidget);
    expect(
      find.byTooltip('Deleted by retention on 21/Oct 04:07 AM UTC'),
      findsOneWidget,
    );
    expect(find.text('7 · 30 d'), findsOneWidget);
    expect(
      find.byTooltip('Retention: Last 7 backups · 30 days'),
      findsOneWidget,
    );
    expect(find.text('1/3'), findsOneWidget);
    expect(
      find.byTooltip(
        [
          'Write: Allowed',
          "Read: It can't be checked yet: no backup has been written here",
          'Delete: Denied',
        ].join('\n'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('/3'), findsOneWidget);
    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Denied'), findsOneWidget);
    expect(find.text("Retention can't delete here"), findsOneWidget);
    expect(find.text('Not checked'), findsOneWidget);
    expect(
      find.text("It can't be checked yet: no backup has been written here"),
      findsOneWidget,
    );
  });
}
