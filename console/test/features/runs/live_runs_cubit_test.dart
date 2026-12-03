import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockRepo extends Mock implements RunsRepo {}

class _MockAuth extends Mock implements AuthCubit {}

void main() {
  late _MockRepo repo;
  late _MockAuth auth;

  /// One per connection opened, in order
  late List<StreamController<RunEvent>> opened;

  setUp(() {
    repo = _MockRepo();
    auth = _MockAuth();
    opened = [];
    when(() => auth.auth).thenReturn(session());
    when(
      () => repo.events(
        workspace: any(named: 'workspace'),
        token: 'jwt',
      ),
    ).thenAnswer((_) {
      final events = StreamController<RunEvent>();
      opened.add(events);
      return events.stream;
    });
  });

  LiveRunsCubit cubit() => LiveRunsCubit(
    auth: auth,
    repo: repo,
    retryFirst: const Duration(milliseconds: 10),
    retryMax: const Duration(milliseconds: 20),
  );

  test(
    'follows a workspace: the greeting, then each run that changes',
    () async {
      final live = cubit()..follow('production');
      final states = <LiveRunsState>[];
      final sub = live.stream.listen(states.add);

      final now = DateTime.now().toUtc().add(const Duration(minutes: 5));
      opened.single
        ..add(RunEvent(now: now))
        ..add(
          RunEvent(
            now: now,
            run: run('r1', status: RunStatus.running),
          ),
        );
      await pumpEventQueue();

      expect(
        states.first,
        isA<LiveRunsConnectedState>().having((s) => s.again, 'again', isFalse),
      );
      expect(
        states.last,
        isA<LiveRunsChangedState>()
            .having((s) => s.workspace, 'workspace', 'production')
            .having((s) => s.run.id, 'run', 'r1'),
      );
      // the clock of the service is 5 minutes ahead of this one
      final ahead = app.clock.now().difference(DateTime.now());
      expect(ahead.inSeconds, closeTo(300, 2));

      // the same workspace again keeps its connection; another one replaces it
      live.follow('production');
      expect(opened, hasLength(1));
      live.follow('staging');
      expect(opened, hasLength(2));
      expect(opened.first.hasListener, isFalse);

      await sub.cancel();
      await live.close();
      app.clock.sync(DateTime.now());
    },
  );

  test('a connection that drops opens again, and says it was down', () async {
    final live = cubit()..follow('production');
    final states = <LiveRunsState>[];
    final sub = live.stream.listen(states.add);

    opened.single.addError(TimeoutException('silent'));
    await pumpEventQueue();
    expect(states.single, isA<LiveRunsDownState>());

    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(opened, hasLength(2));
    opened.last.add(RunEvent(now: DateTime.now()));
    await pumpEventQueue();
    expect(
      states.last,
      isA<LiveRunsConnectedState>().having((s) => s.again, 'again', isTrue),
    );

    // closed by the service: the same
    await opened.last.close();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(opened, hasLength(3));

    await sub.cancel();
    await live.close();
  });

  test('a session that expired ends it, until signed in again', () async {
    final live = cubit()..follow('production');
    opened.single.addError(const SseStatusException(401));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    verify(() => auth.expire()).called(1);
    expect(opened, hasLength(1));

    GlobalEventBus().fire(const AuthLoggedInOkState());
    await pumpEventQueue();
    expect(opened, hasLength(2));
    await live.close();
  });

  test('stops after signing out: nothing opens again', () async {
    final live = cubit()..follow('production');
    opened.single.addError(TimeoutException('silent'));
    await pumpEventQueue();
    live.stop();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(opened, hasLength(1));
    expect(live.state, isA<LiveRunsInitialState>());
    await live.close();
  });
}
