@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/test_app.dart';

void main() {
  final server = TestApp();
  const base = '/api/workspaces/production';

  Map<String, String> headers([String? bearer]) => {
    'authorization': 'Bearer ${bearer ?? server.token}',
    'content-type': 'application/json',
  };

  Future<Map<String, dynamic>> send(
    String method,
    String path,
    Object body, {
    int status = 200,
  }) async {
    final response = method == 'POST'
        ? await server.post(path, headers: headers(), body: jsonEncode(body))
        : await server.put(path, headers: headers(), body: jsonEncode(body));
    expect(response.statusCode, status, reason: response.body);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> events([
    String query = '',
    String? bearer,
  ]) async {
    final response = await server.get(
      '$base/events$query',
      headers: headers(bearer),
    );
    expect(response.statusCode, 200, reason: response.body);
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Map<String, Object?> postgres({
    String name = 'orders-db',
    String host = 'pg.internal',
    String? password = 'p',
  }) => {
    'name': name,
    'type': 'postgres',
    'settings': {
      'host': host,
      // nothing listens there: a test fails at once
      'port': ?(host == '127.0.0.1' ? 1 : null),
      'database': 'orders',
      'username': 'u',
      'password': ?password,
    },
  };

  setUpAll(() async {
    await server.start();
    // The stream never ends: it needs a real socket
    await server.listen(8192);
    await server.createWorkspace('Production');
  });
  tearDownAll(server.stop);

  group('Changes', () {
    test(
      'Should record a source created, changed and deleted, never its secrets',
      () async {
        final source = await send(
          'POST',
          '$base/sources',
          postgres(),
          status: 201,
        );
        final id = source['id'] as String;
        await send(
          'PUT',
          '$base/sources/$id',
          postgres(host: 'pg2.internal', password: 'new-pass'),
        );
        // the same again: nothing changed, nothing recorded
        await send(
          'PUT',
          '$base/sources/$id',
          postgres(host: 'pg2.internal', password: null),
        );
        final deleted = await server.delete(
          '$base/sources/$id',
          headers: headers(),
        );
        expect(deleted.statusCode, 204);

        final list = await events('?subject=$id');
        expect(
          [for (final e in list) e['type']],
          ['source.deleted', 'source.updated', 'source.created'],
        );
        expect(list.every((e) => e['kind'] == 'change'), isTrue);
        expect(list.first['actor'], {
          'kind': 'admin',
          'id': null,
          'name': testUser,
        });
        expect(list.first['subject'], {
          'type': 'source',
          'id': id,
          'name': 'orders-db',
        });
        final changes = list[1]['data']['changes'] as List;
        expect(changes, [
          {
            'field': 'settings.host',
            'before': 'pg.internal',
            'after': 'pg2.internal',
          },
          {'field': 'settings.password', 'secret': true},
        ]);
        expect(
          (list.last['data']['changes'] as List).map((c) => c['field']),
          containsAll(['name', 'type', 'settings.host', 'settings.password']),
        );
        // no value of a secret anywhere
        final all = jsonEncode(list);
        expect(all, isNot(contains('new-pass')));
        expect(all, isNot(contains('"p"')));
      },
    );

    test(
      'Should record each node a canvas save changed, not its place',
      () async {
        Map<String, Object?> node(Map<String, Object?> body, String id) => {
          ...body,
          'id': id,
          'position': {'x': 10, 'y': 10},
        };
        final first = await send('PUT', '$base/canvas', {
          'sources': [node(postgres(name: 'billing-db'), 'new_1')],
          'destinations': [],
          'configs': [],
        });
        final id = (first['ids'] as Map)['new_1'] as String;
        // moved only
        await send('PUT', '$base/canvas', {
          'sources': [
            {
              ...node(postgres(name: 'billing-db', password: null), id),
              'position': {'x': 300, 'y': 10},
            },
          ],
          'destinations': [],
          'configs': [],
        });
        await send('PUT', '$base/canvas', {
          'sources': [node(postgres(name: 'billing', password: null), id)],
          'destinations': [],
          'configs': [],
        });

        final list = await events('?subject=$id');
        expect(
          [for (final e in list) e['type']],
          ['source.updated', 'source.created'],
        );
        expect(list.first['data']['via'], 'canvas');
        expect(list.first['data']['changes'], [
          {'field': 'name', 'before': 'billing-db', 'after': 'billing'},
        ]);
      },
    );

    test('Should record an alert disabled, and its test sent', () async {
      final alert = await send('POST', '$base/alerts', {
        'name': 'ops',
        'type': 'webhook',
        'settings': {'url': 'http://127.0.0.1:1/hook'},
      }, status: 201);
      final id = alert['id'] as String;
      await send('PUT', '$base/alerts/$id/enabled', {'enabled': false});
      await send('POST', '$base/alerts/$id/test', {});

      final list = await events('?subject=$id');
      expect(
        [for (final e in list) e['type']],
        ['alert.sent', 'alert.disabled', 'alert.created'],
      );
      expect(list.first['kind'], 'alert');
      expect(list.first['data']['send']['status'], 'failed');
      expect(list.first['data']['to'], '127.0.0.1');
      // the last send of the alert comes from its events
      final saved = await server.get(
        '$base/alerts/$id',
        headers: server.auth(),
      );
      expect(jsonDecode(saved.body)['last_send']['status'], 'failed');
      expect(jsonEncode(list), isNot(contains('/hook')));
    });
  });

  group('Connection checks', () {
    test('Should record every test of a saved source, not of a form', () async {
      final source = await send(
        'POST',
        '$base/sources',
        postgres(name: 'unreachable', host: '127.0.0.1'),
        status: 201,
      );
      final id = source['id'] as String;
      await send('POST', '$base/sources/test', postgres(host: '127.0.0.1'));
      await send('POST', '$base/sources/$id/test', {});
      await send('POST', '$base/sources/$id/test', {});

      final list = await events('?kind=check&subject=$id');
      expect(list, hasLength(2));
      expect(list.first['type'], 'source.checked');
      expect(list.first['data']['check']['status'], 'failed');
      expect(list.first['data']['previous']['status'], 'failed');
      expect(list.last['data']['previous'], isNull);
    });
  });

  group('List', () {
    test('Should page with before and filter by kind', () async {
      final all = await events();
      expect(all.length, greaterThan(3));
      final page = await events('?limit=2');
      expect(page, hasLength(2));
      final next = await events('?limit=2&before=${page.last['id']}');
      expect(next.first['id'], all[2]['id']);
      expect(await events('?before=evt_unknown'), isEmpty);
      expect(
        (await events('?kind=change')).every((e) => e['kind'] == 'change'),
        isTrue,
      );
      final invalid = await server.get(
        '$base/events?limit=0',
        headers: server.auth(),
      );
      expect(invalid.statusCode, 422);
    });

    test('Should hide the alerts and keys from an API key', () async {
      final key = await send('POST', '$base/keys', {
        'name': 'reader',
        'permissions': ['event.list'],
      }, status: 201);
      final list = await events('', key['key'] as String);
      expect(list, isNotEmpty);
      expect(
        list.map((e) => e['subject']['type']),
        everyElement(isNot(anyOf('alert', 'apikey'))),
      );
      // its own creation is the admin's: in the list of the admin only
      expect(
        (await events('?subject=${key['id']}')).single['type'],
        'apikey.created',
      );
    });
  });

  test('Should stream each event as it is recorded (SSE)', () async {
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:8192$base/events/stream'),
    );
    request.headers.set('authorization', 'Bearer ${server.token}');
    final response = await request.close();
    expect(response.statusCode, 200);
    expect(response.headers.contentType?.mimeType, 'text/event-stream');
    final read = StringBuffer();
    utf8.decoder.bind(response).listen(read.write, onError: (_) {});

    await send('PUT', '/api/workspaces/production', {
      'name': 'Production',
      'description': 'Live',
    });
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect('$read', contains('event: hello'));
    expect('$read', contains('event: event'));
    expect('$read', contains('"type":"workspace.updated"'));
    expect('$read', contains('"after":"Live"'));
  });

  test('Should delete the events and runs older than 90 days, but runs with their backup', () async {
    final db = di.find<AppDatabase>();
    final old = utcNow().subtract(const Duration(days: 91));
    final repo = di.find<EventTableRepo>();
    final event = await repo.insert(
      'evt_old',
      const NewEvent(
        workspace: 'production',
        kind: EventKind.change,
        type: 'workspace.updated',
        actor: Actor(ActorKind.admin, 'admin'),
        subjectType: SubjectType.workspace,
        subjectId: 'production',
        subjectName: 'Production',
      ),
      old,
    );
    Future<void> run(String id, {String? objectKey, DateTime? deletedAt}) =>
        di.find<RunTableRepo>().insert(
          id: id,
          workspace: 'production',
          configId: null,
          configName: 'Orders',
          sourceName: 'orders-db',
          sourceType: SourceType.postgres,
          destinationName: 'bucket',
          destinationType: DestinationType.s3,
          trigger: RunTrigger.schedule,
          status: RunStatus.success,
          startedAt: old,
          destinationId: objectKey == null ? null : 'dst_1',
          objectKey: objectKey,
          deletedAt: deletedAt,
        );
    await run('run_gone');
    await run('run_deleted', objectKey: 'a.gz', deletedAt: old);
    await run('run_alive', objectKey: 'b.gz');

    await di.find<EventService>().prune();

    final events = await db.select(db.eventTable).get();
    expect(events.map((e) => e.id), isNot(contains(event.id)));
    expect(events, isNotEmpty);
    final runs = await db.select(db.runTable).get();
    expect(runs.map((r) => r.id), ['run_alive']);
    expect(runs.single.objectKey, 'b.gz');
  });

  test('Should keep the activity as long as KEEP_ACTIVITY_FOR says', () {
    addTearDown(() => env.put('KEEP_ACTIVITY_FOR', ''));
    expect(EventService().keepFor, const Duration(days: 90));
    env.put('KEEP_ACTIVITY_FOR', '30d');
    expect(EventService().keepFor, const Duration(days: 30));
    env.put('KEEP_ACTIVITY_FOR', '12 H');
    expect(EventService().keepFor, const Duration(hours: 12));
    // a unit is needed, and only one
    for (final wrong in ['90', '1.5d', '1d12h', '2w']) {
      env.put('KEEP_ACTIVITY_FOR', wrong);
      expect(EventService.new, throwsStateError, reason: wrong);
    }
    // zero would delete everything: the service doesn't start
    env.put('KEEP_ACTIVITY_FOR', '0d');
    expect(EventService.new, throwsStateError);
  });
}
