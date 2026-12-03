@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/fake_s3.dart';
import '../../support/test_app.dart';

void main() {
  final server = TestApp();
  final s3 = FakeS3();

  Map<String, String> jsonHeaders() => {
    ...server.auth(),
    'content-type': 'application/json',
  };

  Future<dynamic> post(String path, Object body) async {
    final response = await server.post(
      path,
      headers: jsonHeaders(),
      body: jsonEncode(body),
    );
    expect(response.statusCode, anyOf(200, 201, 202), reason: response.body);
    return jsonDecode(response.body);
  }

  Future<dynamic> getJson(String path) async =>
      jsonDecode((await server.get(path, headers: server.auth())).body);

  /// Runs [configId] of [workspace] and gives the run and the file it wrote.
  Future<(Map<String, dynamic>, Map<String, dynamic>)> backup(
    String workspace,
    String configId,
  ) async {
    final base = '/api/workspaces/$workspace';
    final started = await post('$base/configs/$configId/run', {});
    await di.find<BackupEngine>().idle();
    final Map<String, dynamic> run = await getJson(
      '$base/runs/${started['id']}',
    );
    expect(run['status'], 'success', reason: '${run['log']}');
    final file = utf8.decode(gzip.decode(s3.objects[run['location']]!));
    expect(file, contains('\n  "format": "dumpling"'), reason: 'indented');
    return (run, jsonDecode(file) as Map<String, dynamic>);
  }

  late String sourceId;
  late String configId;

  setUpAll(() async {
    await s3.start();
    await server.start();
    await server.createWorkspace('Production');
    await server.createWorkspace('Staging');
    const base = '/api/workspaces/production';
    sourceId = (await post('$base/sources', {
      'name': 'this-dumpling',
      'type': 'dumpling',
      'settings': <String, Object?>{},
    }))['id'];
    final destinationId = (await post('$base/destinations', {
      'name': 'bucket-backups',
      'type': 's3',
      'settings': {
        'endpoint': s3.endpoint,
        'bucket': 'backups',
        'access_key_id': FakeS3.accessKeyId,
        'secret_access_key': FakeS3.secretAccessKey,
        'path_style': true,
      },
    }))['id'];
    configId = (await post('$base/configs', {
      'name': 'Dumpling nightly',
      'source_id': sourceId,
      'destination_id': destinationId,
      'compression': 'gzip',
      'object_key': '{db}/{run_id}',
      'enabled': false,
    }))['id'];
  });
  tearDownAll(() async {
    await server.stop();
    await s3.stop();
  });

  test('The version is the one of pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsLinesSync(),
      contains('version: $dumplingVersion'),
    );
  });

  test('Should save it with no settings and test it as connected', () async {
    final source = await getJson(
      '/api/workspaces/production/sources/$sourceId',
    );
    expect(source['type'], 'dumpling');
    expect(source['settings'], isEmpty);

    final check = await post(
      '/api/workspaces/production/sources/$sourceId/test',
      {},
    );
    expect(check['status'], 'connected');
    expect(check['server_version'], dumplingVersion);
  });

  test('Should upload the export of its own workspace only', () async {
    final (run, file) = await backup('production', configId);
    expect(run['source_type'], 'dumpling');
    expect(run['location'], 'backups/production/${run['id']}.json.gz');

    expect(file['format'], TransferFile.format);
    expect(file['version'], TransferFile.version);
    final w = (file['workspaces'] as List).single;
    expect(w['workspace']['name'], 'Production');
    expect((w['canvas']['sources'] as List).single['type'], 'dumpling');
    expect(jsonEncode(file), isNot(contains(FakeS3.secretAccessKey)));
  });

  test(
    'Should import its file, and the copy backs up the new workspace',
    () async {
      final (_, file) = await backup('production', configId);
      final created = (await post('/api/import', file) as List).single;
      expect(created['name'], 'Production (2)');
      final slug = created['slug'] as String;

      final configs = await getJson('/api/workspaces/$slug/configs') as List;
      final (run, copy) = await backup(slug, configs.single['id'] as String);
      expect(run['location'], 'backups/$slug/${run['id']}.json.gz');
      expect(
        (copy['workspaces'] as List).single['workspace']['name'],
        'Production (2)',
      );
    },
  );
}
