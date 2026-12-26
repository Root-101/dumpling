@TestOn('vm')
library;

import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/test_app.dart';

void main() {
  final server = TestApp();
  const base = '/api/workspaces/production';
  late String nightly;
  late String hourly;

  Map<String, String> jsonHeaders([Map<String, String>? auth]) => {
    ...(auth ?? server.auth()),
    'content-type': 'application/json',
  };

  Map<String, String> bearer(String key) => {'authorization': 'Bearer $key'};

  Map<String, String> basic(String id, String secret) => {
    'authorization': 'Basic ${base64.encode(utf8.encode('$id:$secret'))}',
  };

  Future<Map<String, dynamic>> post(String path, Object body) async {
    final response = await server.post(
      path,
      headers: jsonHeaders(),
      body: jsonEncode(body),
    );
    expect(response.statusCode, anyOf(200, 201), reason: response.body);
    return jsonDecode(response.body);
  }

  Future<TestResponse> createKey(Object body) =>
      server.post('$base/keys', headers: jsonHeaders(), body: jsonEncode(body));

  Future<Map<String, dynamic>> key(
    List<String> permissions, {
    String name = 'deploy-key',
    List<String> configs = const [],
  }) async {
    final response = await createKey({
      'name': name,
      'permissions': permissions,
      'config_ids': configs,
    });
    expect(response.statusCode, 201, reason: response.body);
    return jsonDecode(response.body);
  }

  setUpAll(() async {
    await server.start();
    await server.createWorkspace('Production');
    await server.createWorkspace('Staging');
    final source = await post('$base/sources', {
      'name': 'orders-db',
      'type': 'postgres',
      'settings': {
        'host': 'pg.internal',
        'database': 'orders',
        'username': 'u',
        'password': 'p',
      },
    });
    final destination = await post('$base/destinations', {
      'name': 'bucket',
      'type': 's3',
      'settings': {
        'endpoint': 'http://127.0.0.1:1',
        'bucket': 'backups',
        'access_key_id': 'a',
        'secret_access_key': 'b',
        'path_style': true,
      },
    });
    Future<String> config(String name) async => (await post('$base/configs', {
      'name': name,
      'source_id': source['id'],
      'destination_id': destination['id'],
    }))['id'];
    nightly = await config('Nightly');
    hourly = await config('Hourly');
  });
  tearDownAll(server.stop);

  group('API keys', () {
    test('Should create a key, shown once and stored as a hash', () async {
      final created = await key(['config.run', 'run.get', 'run.list']);
      final text = created['key'] as String;
      expect(created['id'], startsWith('key_'));
      expect(
        text,
        startsWith('dmp_${(created['id'] as String).substring(4)}_'),
      );
      expect(created['permissions'], ['config.run', 'run.list', 'run.get']);
      expect(created['config_ids'], isEmpty);
      expect(created['last_used_at'], isNull);

      final db = di.find<AppDatabase>();
      final row = await (db.select(
        db.apiKeyTable,
      )..where((t) => t.id.equals(created['id']))).getSingle();
      final secret = text.split('_').last;
      expect(row.secretHash, isNot(contains(secret)));
      expect(row.secretHash, ApiKeyToken.hash(secret));

      final listed =
          jsonDecode(
                (await server.get('$base/keys', headers: server.auth())).body,
              )
              as List;
      final again = listed.firstWhere((k) => k['id'] == created['id']);
      expect(again.containsKey('key'), isFalse);
    });

    test('Should use a key as Bearer or as Basic auth', () async {
      final created = await key(['run.list']);
      final text = created['key'] as String;
      final runs = await server.get('$base/runs', headers: bearer(text));
      expect(runs.statusCode, 200, reason: runs.body);

      final secret = text.substring(text.lastIndexOf('_') + 1);
      final viaBasic = await server.get(
        '$base/runs',
        headers: basic(created['id'], secret),
      );
      expect(viaBasic.statusCode, 200, reason: viaBasic.body);

      final listed =
          jsonDecode(
                (await server.get('$base/keys', headers: server.auth())).body,
              )
              as List;
      expect(
        listed.firstWhere((k) => k['id'] == created['id'])['last_used_at'],
        isNotNull,
      );
    });

    test('Should answer 401 to a wrong or unknown key', () async {
      final created = await key(['run.list']);
      final text = created['key'] as String;
      // Another last character, whatever the random one is
      final last = text.endsWith('x') ? 'y' : 'x';
      final wrong = await server.get(
        '$base/runs',
        headers: bearer('${text.substring(0, text.length - 1)}$last'),
      );
      expect(wrong.statusCode, 401);
      final unknown = await server.get(
        '$base/runs',
        headers: bearer('dmp_aaaaaaaaaaaaaaaa_${'x' * 32}'),
      );
      expect(unknown.statusCode, 401);
    });

    test('Should only reach its own workspace and permissions', () async {
      final text = (await key(['run.list', 'config.list']))['key'] as String;
      final other = await server.get(
        '/api/workspaces/staging/runs',
        headers: bearer(text),
      );
      expect(other.statusCode, 403);
      for (final path in [
        '$base/sources',
        '/api/workspaces',
        '$base/keys',
        '/api/export',
      ]) {
        final response = await server.get(path, headers: bearer(text));
        expect(response.statusCode, 403, reason: path);
      }
      // A key can't make another
      final another = await server.post(
        '$base/keys',
        headers: jsonHeaders(bearer(text)),
        body: jsonEncode({
          'name': 'x',
          'permissions': ['run.list'],
        }),
      );
      expect(another.statusCode, 403);
    });

    test('Should reach only its configs and their runs when limited', () async {
      final text =
          (await key(
                ['config.list', 'config.get', 'config.run', 'run.list'],
                configs: [nightly],
              ))['key']
              as String;
      final configs =
          jsonDecode(
                (await server.get('$base/configs', headers: bearer(text))).body,
              )
              as List;
      expect(configs.map((c) => c['id']), [nightly]);

      final outside = await server.get(
        '$base/configs/$hourly',
        headers: bearer(text),
      );
      expect(outside.statusCode, 404);
      final run = await server.post(
        '$base/configs/$hourly/run',
        headers: bearer(text),
      );
      expect(run.statusCode, 404);
      // nor changes or deletes it, even with the permissions
      final editor =
          (await key(
                ['config.update', 'config.delete'],
                configs: [nightly],
              ))['key']
              as String;
      final delete = await server.delete(
        '$base/configs/$hourly',
        headers: bearer(editor),
      );
      expect(delete.statusCode, 404);
    });

    test('Should refuse what a key can not have (422)', () async {
      for (final body in <Map<String, Object?>>[
        {'name': 'x', 'permissions': <String>[]},
        {
          'name': 'x',
          'permissions': ['workspace.delete'],
        },
        {
          'name': 'x',
          'permissions': ['apikey.create'],
        },
        {
          'name': 'x',
          'permissions': ['auth.session'],
        },
        {
          'name': 'x',
          'permissions': ['config.run'],
          'config_ids': ['cfg_doesnotexist0000'],
        },
        {
          'permissions': ['config.run'],
        },
        // the limit changes nothing without a permission on configs or runs
        {
          'name': 'x',
          'permissions': ['source.list'],
          'config_ids': [nightly],
        },
        // the canvas, a new config and what other configs share would get
        // out of the limit
        for (final p in Permissions.notLimitable)
          {
            'name': 'x',
            'permissions': ['config.run', p],
            'config_ids': [nightly],
          },
      ]) {
        final response = await createKey(body);
        expect(response.statusCode, 422, reason: '$body ${response.body}');
      }
    });

    test('Should drop the canvas from a limited key stored with it', () async {
      final created = await key(['config.run'], configs: [nightly]);
      final db = di.find<AppDatabase>();
      await (db.update(
        db.apiKeyTable,
      )..where((t) => t.id.equals(created['id']))).write(
        const ApiKeyTableCompanion(
          permissions: Value('["config.run","canvas.get"]'),
        ),
      );
      final canvas = await server.get(
        '$base/canvas',
        headers: bearer(created['key']),
      );
      expect(canvas.statusCode, 403);
    });

    test('Should keep a limited key off what other configs share', () async {
      final created = await key(['config.update'], configs: [nightly]);
      final db = di.find<AppDatabase>();
      await (db.update(
        db.apiKeyTable,
      )..where((t) => t.id.equals(created['id']))).write(
        const ApiKeyTableCompanion(
          permissions: Value(
            '["config.update","source.update","destination.update",'
            '"source.test","destination.create"]',
          ),
        ),
      );
      final headers = jsonHeaders(bearer(created['key']));
      for (final (method, path) in [
        ('PUT', 'sources/src_any'),
        ('PUT', 'destinations/dst_any'),
        ('POST', 'sources/test'),
        ('POST', 'destinations'),
        // the order is of every config
        ('PUT', 'configs/order'),
      ]) {
        final response = await (method == 'PUT' ? server.put : server.post)(
          '$base/$path',
          headers: headers,
          body: '{}',
        );
        expect(response.statusCode, 403, reason: '$method $path');
      }
      // a key of every config still reorders them
      final whole = await key(['config.update']);
      final reordered = await server.put(
        '$base/configs/order',
        headers: jsonHeaders(bearer(whole['key'])),
        body: jsonEncode({
          'ids': [hourly, nightly],
        }),
      );
      expect(reordered.statusCode, 200, reason: reordered.body);
    });

    test('Should change a key without changing its secret', () async {
      final created = await key(['run.list'], name: 'grafana');
      final text = created['key'] as String;
      final changed = await server.put(
        '$base/keys/${created['id']}',
        headers: jsonHeaders(),
        body: jsonEncode({
          'name': 'grafana-ro',
          'permissions': ['run.list', 'run.get'],
          'config_ids': [hourly],
        }),
      );
      expect(changed.statusCode, 200, reason: changed.body);
      final body = jsonDecode(changed.body);
      expect(body['name'], 'grafana-ro');
      expect(body['config_ids'], [hourly]);
      expect(body.containsKey('key'), isFalse);
      final still = await server.get('$base/runs', headers: bearer(text));
      expect(still.statusCode, 200);
    });

    test('Should reorder the keys and delete one', () async {
      final keys =
          jsonDecode(
                (await server.get('$base/keys', headers: server.auth())).body,
              )
              as List;
      final ids = [for (final k in keys) k['id'] as String].reversed.toList();
      final reordered = await server.put(
        '$base/keys/order',
        headers: jsonHeaders(),
        body: jsonEncode({'ids': ids}),
      );
      expect(reordered.statusCode, 200, reason: reordered.body);
      expect([for (final k in jsonDecode(reordered.body)) k['id']], ids);

      final partial = await server.put(
        '$base/keys/order',
        headers: jsonHeaders(),
        body: jsonEncode({'ids': ids.skip(1).toList()}),
      );
      expect(partial.statusCode, 422);

      final created = await key(['run.list'], name: 'to-delete');
      final deleted = await server.delete(
        '$base/keys/${created['id']}',
        headers: server.auth(),
      );
      expect(deleted.statusCode, 204);
      final after = await server.get(
        '$base/runs',
        headers: bearer(created['key']),
      );
      expect(after.statusCode, 401);
      final again = await server.delete(
        '$base/keys/${created['id']}',
        headers: server.auth(),
      );
      expect(again.statusCode, 404);
    });
  });
}
