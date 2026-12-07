import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockRepo extends Mock implements CanvasRepo {}

class _MockConfigs extends Mock implements ConfigsRepo {}

class _MockRuns extends Mock implements RunsRepo {}

class _MockAuth extends Mock implements AuthCubit {}

void main() {
  // the labels of the frequencies come from app.intl
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MockRepo repo;
  late _MockConfigs configs;
  late _MockRuns runs;
  late _MockAuth auth;

  setUp(() {
    repo = _MockRepo();
    configs = _MockConfigs();
    runs = _MockRuns();
    auth = _MockAuth();
    when(() => auth.auth).thenReturn(session());
    when(() => repo.get(workspace: 'production', token: 'jwt'))
        .thenAnswer((_) async => backupCanvas());
  });

  Future<BackupsCubit> loaded() async {
    final cubit = BackupsCubit(
      auth: auth,
      repo: repo,
      configs: configs,
      runs: runs,
    );
    // it listens to the bus until it closes: not to the tests after it
    addTearDown(cubit.close);
    await cubit.load('production');
    return cubit;
  }

  List<String> visible(BackupsCubit cubit) =>
      cubit.state.data.visible.map((b) => b.config.id).toList();

  test('the summary counts each health and finds the next run', () async {
    final data = (await loaded()).state.data;
    expect(data.backups.map((b) => b.health), [
      BackupHealth.healthy,
      BackupHealth.failing,
      BackupHealth.paused,
    ]);
    expect(data.backups.first.source.id, 'orders');
    expect(
      (data.count(BackupHealth.healthy), data.count(BackupHealth.failing)),
      (1, 1),
    );
    expect(data.next!.config.id, 'j1');
  });

  test('the manual sort keeps the saved order and drags in it', () async {
    when(
      () => configs.reorder(
        workspace: 'production',
        ids: ['j3', 'j1', 'j2'],
        token: 'jwt',
      ),
    ).thenAnswer((_) async {});
    final cubit = await loaded();
    cubit.sort(BackupSort.manual);
    expect(visible(cubit), ['j1', 'j2', 'j3']);
    await cubit.reorder(2, 0);
    expect(visible(cubit), ['j3', 'j1', 'j2']);
    verify(
      () => configs.reorder(
        workspace: 'production',
        ids: ['j3', 'j1', 'j2'],
        token: 'jwt',
      ),
    ).called(1);
    cubit.filterSource('users');
    expect(cubit.state.data.filtered, isTrue);
  });

  test('the filter, the search and the sort', () async {
    final cubit = await loaded();
    expect(cubit.state.data.sort, BackupSort.manual);
    // the last backup first; one that never ran goes last
    cubit.sort(BackupSort.lastRun);
    expect(visible(cubit), ['j2', 'j1', 'j3']);
    cubit.sort(BackupSort.lastRunOldest);
    expect(visible(cubit), ['j1', 'j2', 'j3']);
    cubit.sort(BackupSort.nextRun);
    expect(visible(cubit), ['j1', 'j2', 'j3']);
    // by the name of the source: media, orders, users
    cubit.sort(BackupSort.name);
    expect(visible(cubit), ['j3', 'j1', 'j2']);

    cubit.filterSource('users');
    expect(visible(cubit), ['j2']);
    expect(cubit.state.data.activeFilters, 1);
    cubit.clearFilters();

    cubit.filterHealth(BackupHealth.failing);
    expect(visible(cubit), ['j2']);
    cubit
      ..clearFilters()
      ..search('media');
    expect(visible(cubit), ['j3']);
  });

  test('an open row loads its recent runs; save and delete reload', () async {
    when(
      () => runs.list(
        workspace: 'production',
        configId: 'j1',
        limit: BackupsCubit.recentRuns,
        token: 'jwt',
      ),
    ).thenAnswer((_) async => [run('r1')]);
    final cubit = await loaded();
    await cubit.loadRecent('j1');
    expect(cubit.state.data.recent['j1']!.single.id, 'r1');

    final j1 = cubit.state.data.backups.first.config;
    when(
      () => configs.update(workspace: 'production', config: j1, token: 'jwt'),
    ).thenAnswer((_) async {});
    expect(await cubit.save(j1), isNull);
    when(
      () => configs.update(workspace: 'production', config: j1, token: 'jwt'),
    ).thenThrow(apiError('name is too long'));
    expect(await cubit.save(j1), 'name is too long');

    when(() => configs.delete(workspace: 'production', id: 'j1', token: 'jwt'))
        .thenAnswer((_) async {});
    await cubit.delete(cubit.state.data.backups.first);
    verify(
      () => configs.delete(workspace: 'production', id: 'j1', token: 'jwt'),
    ).called(1);
    // loaded again after the save and the delete
    verify(() => repo.get(workspace: 'production', token: 'jwt')).called(3);
  });

  test('Run now shows the run, and what comes live says how it ends', () async {
    final started = DateTime.utc(2026, 10, 21);
    when(
      () => repo.runNow(workspace: 'production', configId: 'j2', token: 'jwt'),
    ).thenAnswer(
      (_) async =>
          LastRun(id: 'r9', status: RunStatus.running, startedAt: started),
    );
    final cubit = await loaded();
    await cubit.runNow(cubit.state.data.backups[1]);
    expect(cubit.state, isA<BackupsRunningNowState>());
    expect(cubit.state.data.backups[1].health, BackupHealth.running);

    // how far it is, measured against the last one that succeeded
    await fireLive(
      run(
        'r9',
        configId: 'j2',
        status: RunStatus.running,
        size: 25,
        expected: 100,
      ),
    );
    expect(cubit.state.data.backups[1].config.lastRun!.progress, 0.25);

    final next = DateTime.utc(2026, 10, 22, 2, 30);
    await fireLive(run('r9', configId: 'j2', size: 10), nextRun: next);
    expect(
      cubit.state,
      isA<BackupsRanNowOkState>().having((s) => s.run.sizeBytes, 'size', 10),
    );
    expect(cubit.state.data.backups[1].health, BackupHealth.healthy);
    expect(cubit.state.data.backups[1].config.nextRun, next);
  });

  test('A run nobody started here shows up on its own', () async {
    final cubit = await loaded();
    await fireLive(
      run('r7', configId: 'j1', status: RunStatus.running, trigger: 'api'),
    );
    expect(cubit.state.data.backups[0].health, BackupHealth.running);

    // of another workspace: not this list
    GlobalEventBus().fire(
      LiveRunsChangedState(
        'staging',
        RunEvent(
          now: DateTime.utc(2026, 10, 21),
          run: run('r8', configId: 'j2', status: RunStatus.running),
        ),
      ),
    );
    await pumpEventQueue();
    expect(cubit.state.data.backups[1].health, BackupHealth.failing);
  });

  test('With the connection down, a run in progress is asked for', () async {
    await loaded();
    GlobalEventBus().fire(const LiveRunsDownState('production'));
    await pumpEventQueue();
    // nothing running: nothing to ask
    verify(() => repo.get(workspace: 'production', token: 'jwt')).called(1);

    await fireLive(run('r7', configId: 'j1', status: RunStatus.running));
    GlobalEventBus().fire(const LiveRunsDownState('production'));
    await pumpEventQueue();
    verify(() => repo.get(workspace: 'production', token: 'jwt')).called(1);

    // back after a drop: what ended meanwhile was missed
    GlobalEventBus().fire(
      const LiveRunsConnectedState('production', again: true),
    );
    await pumpEventQueue();
    verify(() => repo.get(workspace: 'production', token: 'jwt')).called(1);
  });
}
