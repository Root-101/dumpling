@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/test_app.dart';

void main() {
  final server = TestApp();

  /// A webhook receiver on a free port: what it got, and what it answers.
  late HttpServer hook;
  final received = <Map<String, dynamic>>[];
  var answer = 200;

  String hookUrl([String path = '/hooks/s3cr3t-token']) =>
      'http://127.0.0.1:${hook.port}$path';

  setUpAll(() async {
    await server.start();
    await server.createWorkspace('Production');
    await server.createWorkspace('Staging');
    AlertService.retryDelay = Duration.zero;
    hook = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    hook.listen((request) async {
      received.add({
        'path': request.uri.path,
        'agent': request.headers.value('user-agent'),
        'length': request.contentLength,
        'body': jsonDecode(await utf8.decodeStream(request)),
      });
      request.response.statusCode = answer;
      if (answer == 302) {
        request.response.headers.set('location', hookUrl('/elsewhere'));
      }
      await request.response.close();
    });
  });
  tearDownAll(() async {
    await hook.close(force: true);
    await server.stop();
  });
  setUp(() {
    received.clear();
    answer = 200;
  });

  String path(String workspace, [String rest = '']) =>
      '/api/workspaces/$workspace/alerts$rest';

  Map<String, String> jsonHeaders({String? language}) => {
    ...server.auth(),
    'content-type': 'application/json',
    'accept-language': ?language,
  };

  Map<String, Object?> webhook({
    String name = 'ops-channel',
    String? url,
    bool withUrl = true,
    String? message,
  }) => {
    'name': name,
    'type': 'webhook',
    'settings': {
      'url': ?(withUrl ? url ?? hookUrl() : null),
      'message': ?message,
    },
  };

  Future<Map<String, dynamic>> created(Object body) async {
    final response = await server.post(
      path('production'),
      headers: jsonHeaders(),
      body: jsonEncode(body),
    );
    expect(response.statusCode, 201, reason: response.body);
    final alert = jsonDecode(response.body) as Map<String, dynamic>;
    expect(
      response.headers['location'],
      '/api/workspaces/production/alerts/${alert['id']}',
    );
    return alert;
  }

  Future<List<dynamic>> list([String workspace = 'production']) async =>
      jsonDecode(
        (await server.get(path(workspace), headers: server.auth())).body,
      );

  Future<void> deleteAll() async {
    for (final alert in await list()) {
      await server.delete(
        path('production', '/${alert['id']}'),
        headers: server.auth(),
      );
    }
  }

  /// A failed run of production, as the engine leaves it.
  Future<RunTableData> failedRun({String error = 'connection refused'}) async {
    final runs = di.find<RunTableRepo>();
    final id = Secrets.newId('run_');
    await runs.insert(
      id: id,
      workspace: 'production',
      configId: null,
      configName: 'orders-nightly',
      sourceName: 'orders-db',
      sourceType: SourceType.postgres,
      destinationName: 'r2-backups',
      destinationType: DestinationType.values.first,
      trigger: RunTrigger.values.first,
      status: RunStatus.failed,
      error: error,
      startedAt: DateTime.utc(2026, 12, 4, 3),
      finishedAt: DateTime.utc(2026, 12, 4, 3, 0, 12),
      durationMs: 12000,
    );
    return (await runs.get('production', id))!;
  }

  group('Alerts', () {
    tearDown(deleteAll);

    test('Should list the types', () async {
      final response = await server.get(
        '/api/alert-types',
        headers: server.auth(),
      );
      expect(response.statusCode, 200);
      expect(
        jsonDecode(response.body),
        contains(equals({'type': 'webhook', 'enabled': true})),
      );
    });

    test('Should create one, enabled, without ever giving its URL', () async {
      final alert = await created(webhook(message: 'Down: {config}'));
      expect(alert['id'], startsWith('alr_'));
      expect(alert['enabled'], isTrue);
      expect(alert['last_send'], isNull);
      expect(alert['settings'], {
        'host': '127.0.0.1',
        'message': 'Down: {config}',
      });

      final listed = await server.get(
        path('production'),
        headers: server.auth(),
      );
      expect(listed.body, isNot(contains('s3cr3t-token')));
      expect(await list('staging'), isEmpty);

      final db = di.find<AppDatabase>();
      final row = await (db.select(
        db.alertTable,
      )..where((t) => t.id.equals(alert['id'] as String))).getSingle();
      expect(row.secretsEncrypted, isNot(contains('s3cr3t')));
      expect(row.settings, isNot(contains('s3cr3t')));
    });

    test('Should refuse what is not valid', () async {
      Future<void> refused(Object body, String field) async {
        final response = await server.post(
          path('production'),
          headers: jsonHeaders(),
          body: jsonEncode(body),
        );
        expect(response.statusCode, 422, reason: response.body);
        expect(response.body, contains(field));
        expect(response.body, isNot(contains('s3cr3t-token')));
      }

      await refused(webhook(withUrl: false), 'settings.url');
      await refused(webhook(url: 'ftp://host/s3cr3t-token'), 'settings.url');
      await refused(webhook(message: 'Bad {password}'), 'settings.message');
      await refused(webhook(name: ' '), 'name');
      await refused({'name': 'x', 'type': 'pager'}, 'type');
      expect(await list(), isEmpty);
    });

    test('Should keep the URL when an edit leaves it out', () async {
      final alert = await created(webhook());
      final response = await server.put(
        path('production', '/${alert['id']}'),
        headers: jsonHeaders(),
        body: jsonEncode(
          webhook(name: 'renamed', withUrl: false, message: 'New {error}'),
        ),
      );
      expect(response.statusCode, 200, reason: response.body);
      expect(response.json['name'], 'renamed');
      expect(response.json['settings']['message'], 'New {error}');

      final test = await server.post(
        path('production', '/${alert['id']}/test'),
        headers: jsonHeaders(),
      );
      expect(test.json['status'], 'sent');
      expect(received.single['path'], '/hooks/s3cr3t-token');
    });

    test('Should send a test of a form in the language asked', () async {
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(language: 'es'),
        body: jsonEncode(webhook()),
      );
      expect(response.statusCode, 200, reason: response.body);
      expect(response.json['status'], 'sent');
      expect(response.json['test'], isTrue);

      final got = received.single;
      expect(got['agent'], 'Dumpling/$dumplingVersion');
      expect(got['length'], greaterThan(0));
      final body = got['body'] as Map<String, dynamic>;
      expect(body['event'], 'test');
      expect(body['workspace'], 'production');
      expect(body['text'], contains('prueba'));
      expect(body['content'], body['text']);
      // Nothing was saved
      expect(await list(), isEmpty);
    });

    test('Should test an edit with the saved URL', () async {
      final alert = await created(webhook());
      final response = await server.post(
        path('production', '/test?alert=${alert['id']}'),
        headers: jsonHeaders(),
        body: jsonEncode(webhook(withUrl: false)),
      );
      expect(response.json['status'], 'sent');
      expect(received, hasLength(1));

      // Of another workspace: not found, nothing sent
      final other = await server.post(
        path('staging', '/test?alert=${alert['id']}'),
        headers: jsonHeaders(),
        body: jsonEncode(webhook(withUrl: false)),
      );
      expect(other.statusCode, 404);
      expect(received, hasLength(1));
    });

    test('Should say why a test failed, without the URL', () async {
      answer = 404;
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(),
        body: jsonEncode(webhook()),
      );
      expect(response.statusCode, 200);
      expect(response.json['status'], 'failed');
      expect(response.json['message'], '127.0.0.1 answered HTTP 404');
      expect(response.body, isNot(contains('s3cr3t-token')));
    });

    test('Should not follow a redirect', () async {
      answer = 302;
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(),
        body: jsonEncode(webhook()),
      );
      expect(response.json['status'], 'failed');
      expect(received.single['path'], '/hooks/s3cr3t-token');
    });

    test('Should fail a test of a host that is not there', () async {
      final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = closed.port;
      await closed.close();
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(),
        body: jsonEncode(webhook(url: 'http://127.0.0.1:$port/s3cr3t-token')),
      );
      expect(response.json['status'], 'failed');
      expect(response.json['message'], contains('127.0.0.1'));
      expect(response.body, isNot(contains('s3cr3t-token')));
    });

    test('Should send a failed run to the enabled alerts only', () async {
      final first = await created(webhook(name: 'default'));
      await created(
        webhook(
          name: 'custom',
          url: hookUrl('/custom'),
          message: '{workspace}/{config}: {error} ({duration}, {run_id})',
        ),
      );
      final off = await created(webhook(name: 'off', url: hookUrl('/off')));
      final disabled = await server.put(
        path('production', '/${off['id']}/enabled'),
        headers: jsonHeaders(),
        body: jsonEncode({'enabled': false}),
      );
      expect(disabled.json['enabled'], isFalse);

      final run = await failedRun();
      await di.find<AlertService>().notifyFailed(run);

      expect(received.map((r) => r['path']), {
        '/hooks/s3cr3t-token',
        '/custom',
      });
      final byPath = {for (final r in received) r['path']: r['body']};
      final body = byPath['/hooks/s3cr3t-token'] as Map<String, dynamic>;
      expect(body['event'], 'run.failed');
      expect(body['workspace'], 'production');
      expect(body['run']['id'], run.id);
      expect(body['run']['status'], 'failed');
      expect(body['run']['error'], 'connection refused');
      expect(
        body['text'],
        'Backup failed: orders-nightly (orders-db → r2-backups) · '
        'connection refused',
      );
      expect(
        byPath['/custom']['text'],
        'production/orders-nightly: connection refused (12 s, ${run.id})',
      );

      final alerts = await list();
      final send = alerts.firstWhere(
        (a) => a['id'] == first['id'],
      )['last_send'];
      expect(send['status'], 'sent');
      expect(send['test'], isFalse);
      expect(
        alerts.firstWhere((a) => a['id'] == off['id'])['last_send'],
        isNull,
      );
    });

    test('Should try again a send that failed, and keep why', () async {
      final alert = await created(webhook());
      answer = 503;
      await di.find<AlertService>().notifyFailed(await failedRun());

      expect(received, hasLength(AlertService.tries));
      final send = (await list()).single['last_send'];
      expect(send['status'], 'failed');
      expect(send['message'], '127.0.0.1 answered HTTP 503');
      expect(alert['id'], (await list()).single['id']);
    });

    test('Should send the runs the engine publishes as failed', () async {
      await created(webhook());
      final run = await failedRun(error: 'from the engine');
      final events = StreamController<RunEvent>();
      addTearDown(events.close);
      di.find<AlertService>().listenTo(events.stream);
      events.add(RunEvent(run));
      for (var i = 0; i < 100 && received.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(received.single['body']['run']['error'], 'from the engine');
    });

    test('Should reorder, and delete', () async {
      final a = await created(webhook(name: 'a'));
      final b = await created(webhook(name: 'b'));
      final reordered = await server.put(
        path('production', '/order'),
        headers: jsonHeaders(),
        body: jsonEncode({
          'ids': [b['id'], a['id']],
        }),
      );
      expect(reordered.statusCode, 200, reason: reordered.body);
      expect((await list()).map((x) => x['name']), ['b', 'a']);

      final gone = await server.delete(
        path('production', '/${a['id']}'),
        headers: server.auth(),
      );
      expect(gone.statusCode, 204);
      final again = await server.get(
        path('production', '/${a['id']}'),
        headers: server.auth(),
      );
      expect(again.statusCode, 404);
      expect(again.json['code'], 'alerts.notFound');
    });

    test('Should be out of reach of an API key', () async {
      for (final permission in Permissions.all.where(
        (p) => p.startsWith('alert.'),
      )) {
        expect(Permissions.grantable, isNot(contains(permission)));
        final response = await server.post(
          '/api/workspaces/production/keys',
          headers: jsonHeaders(),
          body: jsonEncode({
            'name': 'alerts',
            'permissions': [permission],
          }),
        );
        expect(response.statusCode, 422, reason: permission);
      }
    });
  });

  group('Email alerts', () {
    late ServerSocket smtp;
    var accept = true;
    final mails = <Map<String, Object?>>[];

    setUpAll(() async {
      smtp = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      // The least of SMTP a client needs, in clear and with AUTH LOGIN
      smtp.listen((socket) async {
        void say(String line) => socket.write('$line\r\n');
        final mail = <String, Object?>{'to': <String>[]};
        final data = StringBuffer();
        var step = 'command';
        say('220 fake ESMTP');
        await for (final line
            in utf8.decoder.bind(socket).transform(const LineSplitter())) {
          String decoded() => utf8.decode(base64.decode(line));
          switch (step) {
            case 'user':
              mail['user'] = decoded();
              step = 'password';
              say('334 UGFzc3dvcmQ6');
            case 'password':
              mail['password'] = decoded();
              step = 'command';
              say(accept ? '235 ok' : '535 bad credentials');
            case 'data' when line == '.':
              mail['data'] = data.toString();
              mails.add(mail);
              step = 'command';
              say('250 queued');
            case 'data':
              data.writeln(line);
            default:
              if (line.startsWith('EHLO')) {
                say('250-fake');
                say('250 AUTH LOGIN');
              } else if (line == 'AUTH LOGIN') {
                step = 'user';
                say('334 VXNlcm5hbWU6');
              } else if (line.startsWith('RCPT TO')) {
                (mail['to'] as List<String>).add(line);
                say('250 ok');
              } else if (line == 'DATA') {
                step = 'data';
                say('354 go on');
              } else if (line == 'QUIT') {
                say('221 bye');
                await socket.close();
              } else {
                say('250 ok');
              }
          }
        }
      });
    });
    tearDownAll(() => smtp.close());
    setUp(() {
      mails.clear();
      accept = true;
    });
    tearDown(deleteAll);

    Map<String, Object?> email({
      String? password = 'smtp-s3cr3t',
      String security = 'none',
      String? host,
      String? subject,
      Object? to = const ['ops@example.com', 'dba@example.com'],
    }) => {
      'name': 'ops-mail',
      'type': 'email',
      'settings': {
        'host': host ?? '127.0.0.1',
        'port': smtp.port,
        'security': security,
        'username': 'dumpling',
        'password': ?password,
        'from': 'dumpling@example.com',
        'to': to,
        'subject': ?subject,
      },
    };

    test('Should create one without ever giving its password', () async {
      final alert = await created(email(subject: 'Down: {config}'));
      expect(alert['settings'], {
        'host': '127.0.0.1',
        'port': smtp.port,
        'security': 'none',
        'username': 'dumpling',
        'from': 'dumpling@example.com',
        'from_name': null,
        'to': ['ops@example.com', 'dba@example.com'],
        'subject': 'Down: {config}',
        'message': null,
      });
      final db = di.find<AppDatabase>();
      final row = await db.select(db.alertTable).getSingle();
      expect(row.settings, isNot(contains('s3cr3t')));
      expect(Secrets().decrypt(row.id, row.secretsEncrypted), {
        'password': 'smtp-s3cr3t',
      });
    });

    test('Should refuse what is not valid', () async {
      Future<void> refused(Object body, String field) async {
        final response = await server.post(
          path('production'),
          headers: jsonHeaders(),
          body: jsonEncode(body),
        );
        expect(response.statusCode, 422, reason: response.body);
        expect(response.body, contains(field));
      }

      await refused(email(password: null), 'settings.password');
      await refused(email(to: const <String>[]), 'settings.to');
      await refused(email(to: const ['ops@example.com', 'nope']), 'to[1]');
      await refused(email(security: 'ssl3'), 'settings.security');
      await refused(email(subject: 'two\nlines'), 'settings.subject');
      await refused(email(subject: '{nope}'), 'settings.subject');
    });

    test('Should send the test mail in the language asked', () async {
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(language: 'es'),
        body: jsonEncode(email()),
      );
      expect(response.json['status'], 'sent', reason: response.body);

      final mail = mails.single;
      expect(mail['user'], 'dumpling');
      expect(mail['password'], 'smtp-s3cr3t');
      expect(mail['to'], [
        contains('ops@example.com'),
        contains('dba@example.com'),
      ]);
      expect(mail['data'], contains('dumpling@example.com'));
      expect(mail['data'], contains('Dumpling'));
    });

    test(
      'Should send with the name given for the sender, on one line',
      () async {
        final body = email();
        (body['settings']! as Map)['from_name'] =
            ' My  Money\nBcc: x@example.com ';
        final alert = await created(body);
        expect(alert['settings']['from_name'], 'My Money Bcc: x@example.com');

        final response = await server.post(
          path('production', '/${alert['id']}/test'),
          headers: jsonHeaders(),
        );
        expect(response.json['status'], 'sent', reason: response.body);
        final from = (mails.single['data']! as String)
            .split('\n')
            .firstWhere((line) => line.toLowerCase().startsWith('from:'));
        expect(from, contains('My Money Bcc: x@example.com'));
        expect(from, contains('dumpling@example.com'));
      },
    );

    test('Should say why the server refused, without the password', () async {
      accept = false;
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(),
        body: jsonEncode(email()),
      );
      expect(response.json['status'], 'failed');
      expect(response.json['message'], contains('535'));
      expect(response.body, isNot(contains('s3cr3t')));
      expect(mails, isEmpty);
    });

    test('Should not send in clear when it asks for STARTTLS', () async {
      final response = await server.post(
        path('production', '/test'),
        headers: jsonHeaders(),
        body: jsonEncode(email(security: 'starttls')),
      );
      expect(response.json['status'], 'failed');
      expect(mails, isEmpty);
    });

    test('Should not send the saved password to another server', () async {
      final alert = await created(email());
      final response = await server.post(
        path('production', '/test?alert=${alert['id']}'),
        headers: jsonHeaders(),
        body: jsonEncode(email(password: null, host: 'localhost')),
      );
      expect(response.statusCode, 422, reason: response.body);
      expect(response.body, contains('settings.password'));
      expect(mails, isEmpty);
    });

    test('Should mail a failed run, with its subject on one line', () async {
      await created(email(subject: '{config}: {error}'));
      await di.find<AlertService>().notifyFailed(
        await failedRun(error: 'line one\nline two'),
      );
      final data = mails.single['data'] as String;
      expect(data, contains('orders-nightly: line one line two'));
      // The body goes in base64, after the headers
      final body = utf8.decode(
        base64.decode(data.split('\n\n')[1].replaceAll('\n', '')),
      );
      expect(body, contains('(orders-db → r2-backups) · line one'));
      expect((await list()).single['last_send']['status'], 'sent');
    });
  });
}
