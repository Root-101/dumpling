import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockRepo extends Mock implements ActivityRepo {}

class _MockAuth extends Mock implements AuthCubit {}

void main() {
  late _MockRepo repo;
  late _MockAuth auth;
  late List<StreamController<ActivityEvent?>> opened;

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
      final events = StreamController<ActivityEvent?>();
      opened.add(events);
      return events.stream;
    });
    when(
      () => repo.list(
        workspace: 'production',
        kind: any(named: 'kind'),
        subject: any(named: 'subject'),
        limit: any(named: 'limit'),
        token: 'jwt',
      ),
    ).thenAnswer(
      (i) async => i.namedArguments[#kind] == EventKinds.check
          ? [activityEvent('e3', kind: EventKinds.check, subject: 'src_1')]
          : [
              activityEvent('e2', subject: 'src_1'),
              activityEvent(
                'e1',
                kind: EventKinds.alert,
                subjectType: 'alert',
                subjectName: 'ops',
              ),
            ],
    );
  });

  ActivityCubit cubit() => ActivityCubit(
    auth: auth,
    repo: repo,
    retryFirst: const Duration(milliseconds: 10),
    retryMax: const Duration(milliseconds: 20),
  );

  test('loads the events, and filters and searches over them', () async {
    final activity = cubit();
    await activity.load('production');
    expect(activity.state.data.visible.map((e) => e.id), ['e2', 'e1']);

    activity.filterKind(EventKinds.alert);
    expect(activity.state.data.visible.map((e) => e.id), ['e1']);
    expect(activity.state.data.activeFilters, 1);
    activity
      ..clearFilters()
      ..search('orders');
    expect(activity.state.data.visible.map((e) => e.id), ['e2']);
  });

  test(
    'puts a new event on top, marked new, and on the checks shown',
    () async {
      final activity = cubit()..follow('production');
      await activity.load('production');
      await activity.loadChecks('production', 'src_1');
      opened.single
        ..add(null)
        ..add(activityEvent('e4', kind: EventKinds.check, subject: 'src_1'));
      await pumpEventQueue();

      final data = activity.state.data;
      expect(data.events.first.id, 'e4');
      expect(data.events.first.isNew, isTrue);
      expect(data.checks['src_1']!.map((e) => e.id), ['e4', 'e3']);
    },
  );

  test('opens again after a drop, and reloads what was missed', () async {
    final activity = cubit()..follow('production');
    await activity.load('production');
    opened.single.addError(TimeoutException('silent'));
    await pumpEventQueue();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(opened, hasLength(2));

    opened.last.add(null);
    await pumpEventQueue();
    verify(
      () => repo.list(
        workspace: 'production',
        kind: null,
        subject: null,
        limit: null,
        token: 'jwt',
      ),
    ).called(2);
    activity.stop();
  });
}
