import 'package:console/app_exporter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockRepo extends Mock implements AlertsRepo {}

class _MockAuth extends Mock implements AuthCubit {}

AlertModel alert(
  String name, {
  String type = AlertTypes.webhook,
  bool enabled = true,
  Map<String, dynamic>? settings,
}) => AlertModel(
  id: 'alr_$name',
  name: name,
  type: type,
  settings: settings ?? {'host': 'hooks.slack.com', 'message': null},
  enabled: enabled,
);

void main() {
  late _MockRepo repo;
  late _MockAuth auth;
  late AlertsCubit cubit;

  final mail = alert(
    'oncall',
    type: AlertTypes.email,
    enabled: false,
    settings: {
      'host': 'smtp.acme.io',
      'to': ['ops@acme.io', 'dba@acme.io'],
    },
  );

  setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

  setUp(() async {
    repo = _MockRepo();
    auth = _MockAuth();
    when(() => auth.auth).thenReturn(session());
    when(() => repo.list(workspace: 'production', token: 'jwt'))
        .thenAnswer((_) async => [alert('slack'), mail, alert('ntfy')]);
    cubit = AlertsCubit(auth: auth, repo: repo);
    await cubit.load('production');
  });

  tearDown(() => cubit.close());

  List<String> shown() => [
    for (final a in cubit.state.data.visibleAlerts) a.name,
  ];

  test('Should say where each alert sends, never more than a host', () {
    expect(alert('slack').sendsTo, 'hooks.slack.com');
    expect(mail.sendsTo, 'ops@acme.io +1');
  });

  test('Should search by name, type and where it sends', () {
    cubit.search('ACME');
    expect(shown(), ['oncall']);
    cubit.search('webhook');
    expect(shown(), ['slack', 'ntfy']);
    expect(cubit.state.data.filtered, isTrue);
    cubit.clearFilters();
    expect(shown(), ['slack', 'oncall', 'ntfy']);
    expect(cubit.state.data.filtered, isFalse);
  });

  test('Should filter by type and by enabled', () {
    cubit.filterType(AlertTypes.email);
    expect(shown(), ['oncall']);
    cubit.filterEnabled(true);
    expect(shown(), isEmpty);
    expect(cubit.state.data.activeFilters, 2);
    cubit.filterType(null);
    expect(shown(), ['slack', 'ntfy']);
  });

  test('Should disable an alert in place', () async {
    final slack = cubit.state.data.alerts.first;
    when(
      () => repo.setEnabled(
        workspace: 'production',
        id: slack.id,
        enabled: false,
        token: 'jwt',
      ),
    ).thenAnswer((_) async => slack.copyWith(enabled: false));

    await cubit.setEnabled(slack, false);

    expect(cubit.state, isA<AlertsEnabledOkState>());
    expect(cubit.state.data.alerts.first.enabled, isFalse);
    expect(shown(), ['slack', 'oncall', 'ntfy']);
  });

  test('Should keep how a test went as the last send', () async {
    final slack = cubit.state.data.alerts.first;
    final send = AlertSendModel(
      sent: false,
      message: 'hooks.slack.com answered HTTP 404',
      sentAt: DateTime.utc(2026, 12, 4),
    );
    when(
      () => repo.testSaved(workspace: 'production', id: slack.id, token: 'jwt'),
    ).thenAnswer((_) async => send);

    await cubit.test(slack);

    final state = cubit.state as AlertsTestedState;
    expect(state.send.sent, isFalse);
    expect(state.data.alerts.first.lastSend, send);
  });

  test('Should delete, and say why when it fails', () async {
    final slack = cubit.state.data.alerts.first;
    when(() => repo.delete(workspace: 'production', id: slack.id, token: 'jwt'))
        .thenAnswer((_) async {});
    await cubit.delete(slack);
    expect(cubit.state, isA<AlertsDeletedOkState>());
    expect(shown(), ['oncall', 'ntfy']);

    when(() => repo.delete(workspace: 'production', id: mail.id, token: 'jwt'))
        .thenThrow(
          GlobalException(type: GlobalExceptionType.offline, message: ''),
        );
    await cubit.delete(mail);
    expect(cubit.state, isA<AlertsActingErrorState>());
    expect(shown(), ['oncall', 'ntfy']);
  });

  test('Should reorder, and go back when saving the order fails', () async {
    when(
      () => repo.reorder(
        workspace: 'production',
        ids: any(named: 'ids'),
        token: 'jwt',
      ),
    ).thenAnswer((_) async {});
    await cubit.reorder(0, 2);
    final moved = shown();
    expect(moved.toSet(), {'slack', 'oncall', 'ntfy'});
    expect(moved.first, 'oncall');

    when(
      () => repo.reorder(
        workspace: 'production',
        ids: any(named: 'ids'),
        token: 'jwt',
      ),
    ).thenThrow(
      GlobalException(type: GlobalExceptionType.offline, message: ''),
    );
    await cubit.reorder(0, 2);
    expect(cubit.state, isA<AlertsActingErrorState>());
    expect(shown(), moved);
  });

  test('Should send only what the form has, and keep a secret left empty', () {
    expect(
      const AlertFormModel(
        name: 'slack',
        type: AlertTypes.webhook,
        message: ' ',
      ).toRequest(),
      {'name': 'slack', 'type': 'webhook', 'settings': <String, dynamic>{}},
    );
    expect(
      const AlertFormModel(
        name: 'oncall',
        type: AlertTypes.email,
        host: 'smtp.acme.io',
        security: EmailSecurity.tls,
        username: 'alerts',
        from: 'alerts@acme.io',
        fromName: ' My Money ',
        to: ['ops@acme.io'],
        subject: 'Down: {config}',
      ).toRequest()['settings'],
      {
        'host': 'smtp.acme.io',
        'security': 'tls',
        'username': 'alerts',
        'from': 'alerts@acme.io',
        'from_name': 'My Money',
        'to': ['ops@acme.io'],
        'subject': 'Down: {config}',
      },
    );
  });

  test('Should preview a template with the data of a run', () {
    expect(
      AlertForm.preview(
        '{workspace}/{config}: {nope}',
        workspace: 'production',
      ),
      'production/Nightly full: {nope}',
    );
  });

  test('A placeholder goes where the cursor is, not at the end', () {
    const text = 'Failed:  on prod';
    TextEditingValue at(TextSelection selection) => insertAtCursor(
      TextEditingValue(text: text, selection: selection),
      '{config}',
    );

    final cursor = at(const TextSelection.collapsed(offset: 8));
    expect(cursor.text, 'Failed: {config} on prod');
    expect(cursor.selection.baseOffset, 16);
    // over what is selected
    expect(
      at(const TextSelection(baseOffset: 12, extentOffset: 16)).text,
      'Failed:  on {config}',
    );
    // a message never clicked has no cursor
    expect(
      at(const TextSelection.collapsed(offset: -1)).text,
      'Failed:  on prod{config}',
    );
  });

  test('Every placeholder of an alert says what it writes', () {
    expect(
      [for (final (key, _) in AlertForm.placeholdersHelp()) key],
      [for (final name in AlertForm.placeholders) '{$name}'],
    );
  });
}
