@TestOn('vm')
library;

import 'dart:convert';

import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/test_app.dart';

void main() {
  final server = TestApp();

  Future<Map<String, dynamic>> export([String? workspace]) async {
    final response = await server.get(
      workspace == null ? '/api/export' : '/api/export?workspace=$workspace',
      headers: server.auth(),
    );
    expect(response.statusCode, 200, reason: response.body);
    return jsonDecode(response.body);
  }

  Future<TestResponse> import(Object body) => server.post(
    '/api/import',
    headers: {...server.auth(), 'content-type': 'application/json'},
    body: jsonEncode(body),
  );

  Future<List<String>> names() async => [
    for (final w in jsonDecode(
      (await server.get('/api/workspaces', headers: server.auth())).body,
    ) as List)
      w['name'] as String,
  ];

  late String configId;

  setUpAll(() async {
    await server.start();
    await server.createWorkspace('Production');
    await server.createWorkspace('Staging');
    final response = await server.put(
      '/api/workspaces/production/canvas',
      headers: {...server.auth(), 'content-type': 'application/json'},
      body: jsonEncode({
        'sources': [
          {
            'id': 'new_s',
            'name': 'orders-db',
            'type': 'postgres',
            'settings': {
              'host': 'pg.internal',
              'database': 'orders',
              'username': 'u',
              'password': 'pg-secret',
            },
            'position': {'x': 40, 'y': 120},
          },
        ],
        'destinations': [
          {
            'id': 'new_d',
            'name': 'bucket',
            'type': 's3',
            'settings': {
              'endpoint': 'http://127.0.0.1:1',
              'bucket': 'backups',
              'access_key_id': 'key',
              'secret_access_key': 's3-secret',
            },
            'folders': ['orders'],
            'position': {'x': 760, 'y': 120},
          },
        ],
        'configs': [
          {
            'id': 'new_c',
            'name': 'Orders nightly',
            'source_id': 'new_s',
            'destination_id': 'new_d',
            'folder': 'orders',
            'enabled': false,
            'keep_last': 7,
            'position': {'x': 400, 'y': 130},
          },
        ],
      }),
    );
    expect(response.statusCode, 200, reason: response.body);
    configId = (jsonDecode(response.body)['ids'] as Map)['new_c'];
    final destinationId = (jsonDecode(response.body)['ids'] as Map)['new_d'];

    // A run of the last month and one older, which stays behind
    final RunTableRepo runs = di.find();
    Future<void> run(String id, DateTime startedAt) => runs.insert(
      id: id,
      workspace: 'production',
      configId: configId,
      configName: 'Orders nightly',
      sourceName: 'orders-db',
      sourceType: SourceType.postgres,
      destinationName: 'bucket',
      destinationType: DestinationType.s3,
      trigger: RunTrigger.manual,
      status: RunStatus.success,
      location: 'backups/orders/x.dump.gz',
      destinationId: destinationId,
      objectKey: 'orders/x.dump.gz',
      startedAt: startedAt,
      finishedAt: startedAt.add(const Duration(seconds: 3)),
    );
    await run('run_recent', DateTime.now());
    await run('run_old', DateTime.now().subtract(const Duration(days: 40)));
  });
  tearDownAll(server.stop);

  group('Export', () {
    test(
      'Should export one workspace with its credentials encrypted',
      () async {
        final file = await export('production');
        expect(file['format'], 'dumpling');
        expect(file['version'], 1);
        final w = (file['workspaces'] as List).single;
        expect(w['workspace']['name'], 'Production');
        expect((w['canvas']['configs'] as List).single['id'], configId);
        expect((w['secrets'] as Map), hasLength(2));
        expect(jsonEncode(file), isNot(contains('pg-secret')));
        expect(jsonEncode(file), isNot(contains('s3-secret')));
        expect([for (final r in w['runs'] as List) r['id']], ['run_recent']);
      },
    );

    test('Should export every workspace without a slug', () async {
      final file = await export();
      expect(
        [for (final w in file['workspaces'] as List) w['workspace']['name']],
        ['Production', 'Staging'],
      );
    });

    test('Should answer 404 for an unknown workspace', () async {
      final response = await server.get(
        '/api/export?workspace=nope',
        headers: server.auth(),
      );
      expect(response.statusCode, 404);
    });
  });

  group('Import', () {
    test('Should add the workspaces, a taken name with (2)', () async {
      final response = await import(await export('production'));
      expect(response.statusCode, 201, reason: response.body);
      final created = (jsonDecode(response.body) as List).single;
      expect(created['name'], 'Production (2)');
      final slug = created['slug'] as String;

      final canvas = jsonDecode(
        (await server.get(
          '/api/workspaces/$slug/canvas',
          headers: server.auth(),
        )).body,
      );
      final config = (canvas['configs'] as List).single;
      expect(config['id'], isNot(configId));
      expect(config['enabled'], isFalse);
      expect(config['position'], {'x': 400.0, 'y': 130.0});
      expect((canvas['sources'] as List).single['name'], 'orders-db');

      // The credentials came along: decrypted with this key, bound to the new id
      final source = (canvas['sources'] as List).single['id'] as String;
      final row = await SourceTableRepo(di.find()).get(slug, source);
      expect(Secrets().decrypt(source, row!.secretsEncrypted), {
        'password': 'pg-secret',
      });

      final runs = jsonDecode(
        (await server.get(
          '/api/workspaces/$slug/runs',
          headers: server.auth(),
        )).body,
      ) as List;
      expect(runs.single['config_id'], config['id']);
      expect(runs.single['location'], 'backups/orders/x.dump.gz');
      // its retention, and what deletes or downloads its backups, came along
      expect(config['keep_last'], 7);
      expect(config['keep_days'], isNull);
      expect(
        runs.single['destination_id'],
        (canvas['destinations'] as List).single['id'],
      );
      expect(runs.single['object_key'], 'orders/x.dump.gz');
    });

    test('Should count up: a second import is Production (3)', () async {
      final response = await import(await export('production'));
      expect(
        (jsonDecode(response.body) as List).single['name'],
        'Production (3)',
      );
    });

    test('Should refuse credentials of another key, adding nothing', () async {
      final file = await export('production');
      final secrets =
          (file['workspaces'] as List).single['secrets']
              as Map<String, dynamic>;
      final id = secrets.keys.first;
      secrets[id] = SecretCipher('another-key')
          .encrypt('{"password":"x"}', associatedData: id);
      final before = await names();

      final response = await import(file);
      expect(response.statusCode, 422, reason: response.body);
      expect(response.body, contains('workspaces[0].secrets.$id'));
      expect(await names(), before);
    });

    test('Should delete what it added when a later workspace fails', () async {
      final file = await export();
      // Staging gets a config that points at no source
      ((file['workspaces'] as List)[1]['canvas']['configs'] as List).add({
        'id': 'cfg_x',
        'name': 'broken',
        'source_id': 'src_missing',
        'destination_id': 'dst_missing',
      });
      final before = await names();

      final response = await import(file);
      expect(response.statusCode, 422, reason: response.body);
      expect(await names(), before);
    });

    test('Should refuse a file of a newer version, saying so', () async {
      final file = await export('production');
      file['version'] = TransferFile.version + 1;
      final before = await names();

      final response = await import(file);
      expect(response.statusCode, 422, reason: response.body);
      expect(response.body, contains('newer Dumpling'));
      expect(await names(), before);
    });

    test('Should refuse a run that is not finished', () async {
      for (final status in ['queued', 'running']) {
        final file = await export('production');
        ((file['workspaces'] as List).single['runs'] as List).first['status'] =
            status;
        final before = await names();

        final response = await import(file);
        expect(response.statusCode, 400, reason: response.body);
        expect(response.body, contains('runs[0].status'));
        expect(await names(), before);
      }
    });

    test('Should refuse a file that is not an export', () async {
      final response = await import({'format': 'other', 'workspaces': []});
      expect(response.statusCode, 422, reason: response.body);
      expect(response.body, contains('format'));
    });

    test('Should move the alerts, their URL encrypted', () async {
      await server.createWorkspace('Alerting');
      const base = '/api/workspaces/alerting/alerts';
      final headers = {...server.auth(), 'content-type': 'application/json'};
      Future<String> alert(String name) async {
        final response = await server.post(
          base,
          headers: headers,
          body: jsonEncode({
            'name': name,
            'type': 'webhook',
            'settings': {
              'url': 'https://hooks.example.com/$name-t0ken',
              'message': 'Down: {config}',
            },
          }),
        );
        expect(response.statusCode, 201, reason: response.body);
        return response.json['id'] as String;
      }

      await alert('on');
      final off = await alert('off');
      await server.put(
        '$base/$off/enabled',
        headers: headers,
        body: jsonEncode({'enabled': false}),
      );

      final file = await export('alerting');
      expect(jsonEncode(file), isNot(contains('t0ken')));
      final exported = (file['workspaces'] as List).single['alerts'] as List;
      expect(exported.map((a) => a['name']), ['on', 'off']);

      final response = await import(file);
      expect(response.statusCode, 201, reason: response.body);
      final slug = (jsonDecode(response.body) as List).single['slug'];
      final db = di.find<AppDatabase>();
      final rows = await (db.select(
        db.alertTable,
      )..where((t) => t.workspaceSlug.equals(slug as String))).get();
      expect(
        {for (final row in rows) row.name: row.enabled},
        {'on': true, 'off': false},
      );
      for (final row in rows) {
        expect(jsonDecode(row.settings), {
          'host': 'hooks.example.com',
          'message': 'Down: {config}',
        });
        expect(Secrets().decrypt(row.id, row.secretsEncrypted), {
          'url': 'https://hooks.example.com/${row.name}-t0ken',
        });
      }

      // Encrypted with another key: nothing is added
      final secrets =
          (file['workspaces'] as List).single['secrets']
              as Map<String, dynamic>;
      secrets[off] = SecretCipher('another-key')
          .encrypt('{"url":"https://x.example.com"}', associatedData: off);
      final before = await names();
      final refused = await import(file);
      expect(refused.statusCode, 422, reason: refused.body);
      expect(refused.body, contains('workspaces[0].secrets.$off'));
      expect(await names(), before);
    });
  });
}
