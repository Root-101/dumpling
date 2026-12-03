import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockRepo extends Mock implements RunsRepo {}

class _MockAuth extends Mock implements AuthCubit {}

void main() {
  late _MockRepo repo;
  late _MockAuth auth;

  setUp(() {
    repo = _MockRepo();
    auth = _MockAuth();
    when(() => auth.auth).thenReturn(session());
    when(() => repo.list(workspace: 'production', token: 'jwt')).thenAnswer(
      (_) async => [
        run('r3', status: RunStatus.running),
        run('r2', config: 'Hourly users', status: RunStatus.failed),
        run('r1', destinationType: 'local'),
      ],
    );
  });

  Future<RunsCubit> loaded() async {
    final cubit = RunsCubit(auth: auth, repo: repo);
    // it listens to the bus until it closes: not to the tests after it
    addTearDown(cubit.close);
    await cubit.load('production');
    return cubit;
  }

  test('the search and the filters narrow the runs loaded', () async {
    final cubit = await loaded();
    List<String> visible() =>
        cubit.state.data.visibleRuns.map((r) => r.id).toList();
    expect(visible(), ['r3', 'r2', 'r1']);

    cubit.filterStatus(RunStatus.failed);
    expect(visible(), ['r2']);
    cubit
      ..filterStatus(null)
      ..filterDestinationType('local');
    expect(visible(), ['r1']);
    expect(cubit.state.data.activeFilters, 1);

    cubit
      ..clearFilters()
      ..search('HOURLY');
    expect(visible(), ['r2']);
    cubit.clearFilters();
    expect((visible().length, cubit.state.data.activeFilters), (3, 0));
  });

  test('filters by who started a run and finds it by its label', () async {
    // startedBy reads the translations
    TestWidgetsFlutterBinding.ensureInitialized();
    when(() => repo.list(workspace: 'production', token: 'jwt')).thenAnswer(
      (_) async => [
        run('r4', status: RunStatus.queued, trigger: 'api', keyName: 'bot'),
        run('r3', trigger: 'api', label: 'v1.4.2', keyName: 'deploy-key'),
        run('r2', trigger: 'manual'),
        run('r1'),
      ],
    );
    final cubit = await loaded();
    List<String> visible() =>
        cubit.state.data.visibleRuns.map((r) => r.id).toList();

    cubit.filterTrigger('api');
    expect(visible(), ['r4', 'r3']);
    expect(cubit.state.data.activeFilters, 1);
    cubit
      ..clearFilters()
      ..search('v1.4');
    expect(visible(), ['r3']);
    cubit.search('deploy-key');
    expect(visible(), ['r3']);
    expect(
      cubit.state.data.visibleRuns.single.startedBy,
      contains('deploy-key'),
    );
  });

  test('a detail is kept until its run changes', () async {
    when(
      () => repo.get(
        workspace: 'production',
        id: any(named: 'id'),
        token: 'jwt',
      ),
    ).thenAnswer((i) async {
      final id = i.namedArguments[#id] as String;
      return run(
        id,
        status: id == 'r3' ? RunStatus.running : RunStatus.success,
        log: ['Connected'],
      );
    });
    final cubit = await loaded();
    await cubit.detail(cubit.state.data.runs[0]); // r3, running
    await cubit.detail(cubit.state.data.runs[2]); // r1
    expect(cubit.state.data.details.keys, {'r3', 'r1'});
    expect(cubit.state.data.details['r1']!.logText, contains('Connected'));

    // r3 ended: its detail (without log yet) is dropped, r1 stays
    when(
      () => repo.list(workspace: 'production', token: 'jwt'),
    ).thenAnswer((_) async => [run('r3'), run('r1', destinationType: 'local')]);
    await cubit.reload();
    expect(cubit.state.data.details.keys, {'r1'});
  });

  test('a detail that fails says why and keeps the list', () async {
    when(() => repo.get(workspace: 'production', id: 'r1', token: 'jwt'))
        .thenThrow(apiError('Not found'));
    final cubit = await loaded();
    await cubit.detail(cubit.state.data.runs[2]);
    expect(cubit.state, isA<RunsLoadingDetailErrorState>());
    expect(
      (cubit.state as RunsLoadingDetailErrorState).exception.intlMessage,
      'Not found',
    );
    expect(cubit.state.data.runs, hasLength(3));
  });

  test('a run followed live shows in the list and in its detail', () async {
    final cubit = await loaded();
    // a new one goes first
    await fireLive(
      run('r4', status: RunStatus.running, log: ['Checking the connection']),
    );
    expect(cubit.state, isA<RunsFollowedState>());
    expect(cubit.state.data.runs.map((r) => r.id), ['r4', 'r3', 'r2', 'r1']);

    // one already there changes in place, with the log it has so far
    await fireLive(
      run(
        'r3',
        status: RunStatus.running,
        size: 50,
        expected: 200,
        log: ['Checking the connection', 'Connected: 16.4'],
      ),
    );
    final data = cubit.state.data;
    expect(data.runs.map((r) => r.id), ['r4', 'r3', 'r2', 'r1']);
    expect(data.details['r3']!.log, hasLength(2));
    expect(data.details['r3']!.progress, 0.25);
    expect(data.details['r3']!.steps.first.state, RunStepState.done);

    // its dialog asks the service, which has no log until the run ends: what
    // is followed stays
    when(() => repo.get(workspace: 'production', id: 'r3', token: 'jwt'))
        .thenAnswer((_) async => run('r3', status: RunStatus.running, log: []));
    await cubit.detail(data.runs[1]);
    expect(cubit.state.data.details['r3']!.log, hasLength(2));

    // ended: as the service says
    await fireLive(run('r3', log: ['Uploaded 5 bytes in 1 s']));
    expect(cubit.state.data.runs[1].status, RunStatus.success);
  });

  test('a run followed before the list loads waits in its detail', () async {
    final cubit = RunsCubit(auth: auth, repo: repo);
    await fireLive(run('r9', status: RunStatus.running, log: ['Checking']));
    expect(cubit.state.data.workspace, 'production');
    expect(cubit.state.data.runs, isEmpty);
    expect(cubit.state.data.details['r9']!.log, hasLength(1));
  });

  test('how far a run is: against the last one, unknown once past it', () {
    expect(run('r', status: RunStatus.running, size: 5).progress, isNull);
    expect(
      run('r', status: RunStatus.running, size: 300, expected: 200).progress,
      isNull,
    );
    expect(
      run('r', status: RunStatus.running, size: 199, expected: 200).percent,
      99,
    );
    expect(run('r', size: 100, expected: 200).progress, isNull);
    expect(
      run('r', status: RunStatus.running, size: 126, expected: 200).percent,
      63,
    );
    expect(run('r', status: RunStatus.running, size: 5).percent, isNull);
  });
}
