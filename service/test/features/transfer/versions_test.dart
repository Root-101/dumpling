@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/test_app.dart';

/// `exports/vN.json` is a real export of version N of the file, written by a
/// released Dumpling with the key of these tests (v1: 0.1.7). They are never
/// regenerated: what this code must go on importing is what was written then.
void main() {
  final server = TestApp();
  File export(int version) =>
      File('test/features/transfer/exports/v$version.json');

  setUpAll(server.start);
  tearDownAll(server.stop);

  for (var v = 1; v <= TransferFile.version; v++) {
    test('Should import an export of version $v', () async {
      expect(
        export(v).existsSync(),
        isTrue,
        reason: 'a new version of the file comes with a real export of it',
      );
      final file = jsonDecode(export(v).readAsStringSync());
      expect(file['version'], v);

      final response = await server.post(
        '/api/import',
        headers: server.auth(),
        body: file,
      );
      expect(response.statusCode, 201, reason: response.body);
      final created = jsonDecode(response.body) as List;
      expect([for (final w in created) w['name']], ['Production', 'Staging']);

      final slug = created.first['slug'] as String;
      final canvas = jsonDecode(
        (await server.get(
          '/api/workspaces/$slug/canvas',
          headers: server.auth(),
        )).body,
      );
      final source = (canvas['sources'] as List).single;
      expect(source['name'], 'orders-db');
      expect(source['settings']['host'], 'pg.internal');
      expect((canvas['destinations'] as List).single['folders'], ['orders']);
      final config = (canvas['configs'] as List).single;
      expect(config['name'], 'Orders nightly');
      expect(config['enabled'], isFalse);

      // its credentials decrypt, bound to the new id
      final row = await SourceTableRepo(di.find()).get(slug, source['id']);
      expect(Secrets().decrypt(source['id'], row!.secretsEncrypted), {
        'password': 'pg-secret',
      });

      final runs = jsonDecode(
        (await server.get(
          '/api/workspaces/$slug/runs',
          headers: server.auth(),
        )).body,
      ) as List;
      expect(runs.single['config_id'], config['id']);
      expect(runs.single['status'], 'success');

      for (final w in created) {
        await server.delete(
          '/api/workspaces/${w['slug']}',
          headers: server.auth(),
        );
      }
    });

    if (v < TransferFile.version) {
      test('Should have the step that reads version $v', () {
        expect(TransferFile.upgrades, contains(v));
      });
    }
  }

  group('TransferFile.upgrade', () {
    final steps = {
      1: (Map<String, dynamic> json) => {...json, 'a': 1},
      2: (Map<String, dynamic> json) => {...json, 'b': json['a'] + 1},
    };

    test('Should chain the steps from the version of the file', () {
      expect(
        TransferFile.upgrade(
          {'format': 'dumpling', 'version': 1},
          to: 3,
          steps: steps,
        ),
        {'format': 'dumpling', 'version': 3, 'a': 1, 'b': 2},
      );
      expect(
        TransferFile.upgrade(
          {'format': 'dumpling', 'version': 2, 'a': 5},
          to: 3,
          steps: steps,
        ),
        {'format': 'dumpling', 'version': 3, 'a': 5, 'b': 6},
      );
    });

    test('Should leave what it does not read as it is', () {
      for (final file in [
        {'format': 'dumpling', 'version': 3},
        {'format': 'dumpling', 'version': 4},
        {'format': 'dumpling', 'version': 0},
        {'format': 'dumpling', 'version': '1'},
        {'format': 'other', 'version': 1},
        <String, dynamic>{},
      ]) {
        expect(TransferFile.upgrade(file, to: 3, steps: steps), same(file));
      }
    });
  });
}
