@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:service/dumpling.dart';
import 'package:test/test.dart';

import '../../support/fake_s3.dart';
import '../../support/test_app.dart';

/// A PostgreSQL that dumps [data] without a server or pg_dump. With [failAt]
/// the dump breaks after that many bytes; with [hold] it waits for it first.
class FakeSourceDriver extends PostgresSourceDriver {
  List<int> data = utf8.encode('-- dump of orders\n' * 50);
  int? failAt;
  CheckStatus status = CheckStatus.connected;
  Completer<void>? hold;

  @override
  Future<ConnectionCheck> testConnection(
    SourceSettings settings,
    Map<String, String> secrets,
  ) async => ConnectionCheck(
    status: status,
    serverVersion: '16.4',
    toolVersion: 'pg_dump 18.0',
    message: status == CheckStatus.failed ? 'Connection refused' : null,
    durationMs: 1,
    checkedAt: DateTime.now().toUtc(),
  );

  @override
  Stream<List<int>> dump(
    SourceSettings settings,
    Map<String, String> secrets,
    String workspace,
  ) async* {
    await hold?.future;
    for (var i = 0; i < data.length; i += 100) {
      if (failAt != null && i >= failAt!) {
        throw DumpException('pg_dump exited with code 1: connection lost');
      }
      yield data.sublist(i, i + 100 > data.length ? data.length : i + 100);
    }
  }
}

/// A database that fails when a queued run starts (a full disk).
class _FailingStart extends RunTableRepo {
  _FailingStart(super.db);

  @override
  Future<void> start(String id, DateTime at) =>
      Future.error(Exception('database or disk is full'));
}

void main() {
  final server = TestApp();
  final s3 = FakeS3();
  final fake = FakeSourceDriver();
  final original = SourceDriver.drivers[SourceType.postgres]!;

  late String sourceId;
  late String destinationId;
  const base = '/api/workspaces/production';

  Map<String, String> jsonHeaders() => {
    ...server.auth(),
    'content-type': 'application/json',
  };

  Future<Map<String, dynamic>> post(String path, Object body) async {
    final response = await server.post(
      path,
      headers: jsonHeaders(),
      body: jsonEncode(body),
    );
    expect(response.statusCode, anyOf(200, 201, 202), reason: response.body);
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> getJson(String path) async =>
      jsonDecode((await server.get(path, headers: server.auth())).body);

  Future<List<dynamic>> getList(String path) async =>
      jsonDecode((await server.get(path, headers: server.auth())).body);

  Future<String> config({
    String name = 'Orders nightly',
    String compression = 'gzip',
    bool enabled = true,
  }) async => (await post('$base/configs', {
    'name': name,
    'source_id': sourceId,
    'destination_id': destinationId,
    'folder': 'orders',
    'compression': compression,
    'object_key': '{db}/{run_id}',
    'enabled': enabled,
  }))['id'];

  /// Runs [configId] now and waits for the run to end.
  Future<Map<String, dynamic>> runToEnd(String configId) async {
    final started = await post('$base/configs/$configId/run', {});
    expect(started['status'], 'running');
    expect(started['trigger'], 'manual');
    await di.find<BackupEngine>().idle();
    return getJson('$base/runs/${started['id']}');
  }

  setUpAll(() async {
    SourceDriver.drivers[SourceType.postgres] = fake;
    await s3.start();
    await server.start();
    // The stream of the workspace never ends: it needs a real socket
    await server.listen(8190);
    await server.createWorkspace('Production');
    sourceId = (await post('$base/sources', {
      'name': 'orders-db',
      'type': 'postgres',
      'settings': {
        'host': 'pg.internal',
        'database': 'orders',
        'username': 'u',
        'password': 'p',
      },
    }))['id'];
    destinationId = (await post('$base/destinations', {
      'name': 'bucket-backups',
      'type': 's3',
      'settings': {
        'endpoint': s3.endpoint,
        'bucket': 'backups',
        'access_key_id': FakeS3.accessKeyId,
        'secret_access_key': FakeS3.secretAccessKey,
        'path_style': true,
      },
      'folders': ['orders'],
    }))['id'];
  });
  tearDownAll(() async {
    SourceDriver.drivers[SourceType.postgres] = original;
    await server.stop();
    await s3.stop();
  });
  setUp(() {
    s3.reset();
    fake
      ..failAt = null
      ..status = CheckStatus.connected
      ..hold = null;
  });

  group('BackupEngine', () {
    test('Should dump, gzip and upload a backup', () async {
      final id = await config();
      final run = await runToEnd(id);
      expect(run['status'], 'success', reason: '${run['log']}');
      expect(run['config_id'], id);
      expect(run['source_type'], 'postgres');
      expect(run['destination_type'], 's3');
      expect(run['location'], 'backups/orders/orders/${run['id']}.dump.gz');
      expect(run['finished_at'], isNotNull);
      // measured: the times are stored to the second, which made it 0
      expect(run['duration_ms'], allOf(greaterThan(0), lessThan(60000)));
      expect(run['error'], isNull);
      expect(
        (run['log'] as List).map((l) => l['message']).join('\n'),
        contains('Uploaded'),
      );

      // The config shows it as its last run, in the list and the detail
      expect((await getJson('$base/configs/$id'))['last_run']['id'], run['id']);
      final listed = await server.get('$base/configs', headers: server.auth());
      final listedConfig = (jsonDecode(listed.body) as List).firstWhere(
        (c) => c['id'] == id,
      );
      expect(listedConfig['last_run']['status'], 'success');

      final object = s3.objects[run['location']]!;
      expect(run['size_bytes'], object.length);
      expect(gzip.decode(object), fake.data);
    });

    test('Should upload the plain dump without compression', () async {
      final run = await runToEnd(
        await config(name: 'Plain', compression: 'none'),
      );
      expect(run['location'], endsWith('.dump'));
      expect(s3.objects[run['location']], fake.data);
    });

    test('Should fail without leaving anything when the dump breaks', () async {
      fake.failAt = 300;
      final run = await runToEnd(await config(name: 'Breaks'));
      expect(run['status'], 'failed');
      expect(run['error'], contains('connection lost'));
      expect(s3.objects, isEmpty);
      expect(s3.openUploads, isEmpty);
    });

    test(
      'Should fail before dumping when the source does not connect',
      () async {
        fake.status = CheckStatus.failed;
        final run = await runToEnd(await config(name: 'Offline'));
        expect(run['status'], 'failed');
        expect(run['error'], 'Could not connect: Connection refused');
        expect(run['location'], isNull);
        expect(s3.requests, isEmpty);
        // the source's last check is the run's, not an older test
        final check = (await getJson('$base/sources/$sourceId'))['last_check'];
        expect(check['status'], 'failed');
        expect(check['message'], 'Connection refused');
      },
    );

    test(
      'Should queue a run asked for while its config runs, then start it',
      () async {
        final id = await config(name: 'Slow');
        fake.hold = Completer<void>();
        final first = await post('$base/configs/$id/run', {});
        final second = await post('$base/configs/$id/run', {'label': 'v1.4.2'});
        final third = await post('$base/configs/$id/run', {});
        expect(first['status'], 'running');
        expect(second['status'], 'queued');
        expect(second['label'], 'v1.4.2');
        expect(third['status'], 'queued');

        fake.hold!.complete();
        await di.find<BackupEngine>().idle();
        final runs = [
          for (final r in [first, second, third])
            await getJson('$base/runs/${r['id']}'),
        ];
        expect(runs.map((r) => r['status']), everyElement('success'));
        // One after the other, in the order they were asked for
        for (final (before, after) in [
          (runs[0], runs[1]),
          (runs[1], runs[2]),
        ]) {
          expect(
            DateTime.parse(after['started_at'])
                .isBefore(DateTime.parse(before['finished_at'])),
            isFalse,
          );
        }
      },
    );

    test('Should refuse a label that is not a short name (422)', () async {
      final id = await config(name: 'Labels');
      for (final label in ['has space', 'a/b', 'x' * 65]) {
        final response = await server.post(
          '$base/configs/$id/run',
          headers: jsonHeaders(),
          body: jsonEncode({'label': label}),
        );
        expect(response.statusCode, 422, reason: label);
        expect(response.body, contains('label'));
      }
    });

    test(
      'Should mark a run started with an API key, and find it by label',
      () async {
        final id = await config(name: 'Deploy');
        final key = await post('$base/keys', {
          'name': 'deploy-key',
          'permissions': ['config.run', 'run.get', 'run.list'],
          'config_ids': [id],
        });
        final started = jsonDecode(
          (await server.post(
            '$base/configs/$id/run',
            headers: {
              'authorization': 'Bearer ${key['key']}',
              'content-type': 'application/json',
            },
            body: jsonEncode({'label': 'release-42'}),
          )).body,
        );
        expect(started['trigger'], 'api');
        expect(started['key_id'], key['id']);
        expect(started['key_name'], 'deploy-key');
        expect(started['label'], 'release-42');
        await di.find<BackupEngine>().idle();

        final found = jsonDecode(
          (await server.get(
            '$base/runs?label=release-42&trigger=api',
            headers: server.auth(),
          )).body,
        ) as List;
        expect(found.single['id'], started['id']);

        // The key shows the last run it started
        final keys = jsonDecode(
          (await server.get('$base/keys', headers: server.auth())).body,
        ) as List;
        final listed = keys.firstWhere((k) => k['id'] == key['id']);
        expect(listed['last_run']['label'], 'release-42');
        expect(listed['last_run']['config_name'], 'Deploy');
        expect(listed['last_used_at'], isNotNull);
      },
    );

    test('Should stream a run until it ends (SSE)', () async {
      RunService.eventsEvery = const Duration(milliseconds: 50);
      final id = await config(name: 'Followed');
      fake.hold = Completer<void>();
      final started = await post('$base/configs/$id/run', {});
      // The answer streams until the run ends: it is complete once released
      final events = server.get(
        '$base/runs/${started['id']}/events',
        headers: server.auth(),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      fake.hold!.complete();
      final response = await events.timeout(const Duration(seconds: 10));
      expect(response.statusCode, 200);
      expect(response.headers['content-type'], startsWith('text/event-stream'));
      final body = response.body;
      expect(body, contains('event: run'));
      expect(body, contains('"status":"running"'));
      expect(body, contains('event: end'));
      final end = body.split('event: end').last;
      expect(end, contains('"status":"success"'));
      await di.find<BackupEngine>().idle();

      // A run that ended answers end at once
      final again = await server.get(
        '$base/runs/${started['id']}/events',
        headers: server.auth(),
      );
      expect(again.body, contains('event: end'));
      expect(again.body, isNot(contains('event: run')));
    });

    test('Should publish every change of a run as it happens', () async {
      BackupEngine.progressEvery = Duration.zero;
      addTearDown(
        () => BackupEngine.progressEvery = const Duration(seconds: 1),
      );
      final engine = di.find<BackupEngine>();
      final id = await config(name: 'Live');
      final events = <RunEvent>[];
      final changes = engine.events
          .where((event) => event.run.configId == id)
          .listen(events.add);
      addTearDown(changes.cancel);

      final first = await runToEnd(id);
      expect(events.first.run.status, RunStatus.running);
      expect(events.first.log, isEmpty);
      expect(events.first.nextRun, isNotNull);
      // the log only grows, and the bytes of the dump come before the end
      final lines = [for (final event in events) event.log.length];
      expect(lines, [...lines]..sort());
      expect(events.any((e) => !e.ended && e.run.sizeBytes > 0), isTrue);
      final end = events.last;
      expect(end.run.status, RunStatus.success);
      expect(end.run.sizeBytes, first['size_bytes']);
      expect(end.log.last.message, startsWith('Uploaded'));
      expect(end.expectedBytes, isNull);
      expect(events.where((e) => e.ended), hasLength(1));

      // the next one is measured against it; a queued one is published too
      events.clear();
      fake.hold = Completer<void>();
      await post('$base/configs/$id/run', {});
      final queued = await post('$base/configs/$id/run', {});
      expect(
        engine.live.map((e) => e.run.status),
        containsAll([RunStatus.running, RunStatus.queued]),
      );
      fake.hold!.complete();
      await engine.idle();
      // the stream hands its events over a moment later
      await pumpEventQueue();
      expect(engine.live, isEmpty);
      expect(events.last.expectedBytes, first['size_bytes']);
      expect(
        events
            .where((e) => e.run.id == queued['id'])
            .map((e) => e.run.status)
            .toSet(),
        [RunStatus.queued, RunStatus.running, RunStatus.success],
      );
    });

    test('Should stream the runs of the workspace (SSE)', () async {
      final id = await config(name: 'Watched');
      final other = await config(name: 'Unwatched');
      final limited = await post('$base/keys', {
        'name': 'watch-key',
        'permissions': ['run.get'],
        'config_ids': [other],
      });
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      Future<StringBuffer> open(String bearer) async {
        final request = await client.getUrl(
          Uri.parse('http://127.0.0.1:8190$base/runs/events'),
        );
        request.headers.set('authorization', 'Bearer $bearer');
        final response = await request.close();
        expect(response.statusCode, 200);
        expect(response.headers.contentType?.mimeType, 'text/event-stream');
        final read = StringBuffer();
        utf8.decoder.bind(response).listen(read.write, onError: (_) {});
        return read;
      }

      // already running when the stream opens: it comes at once
      fake.hold = Completer<void>();
      final started = await post('$base/configs/$id/run', {});
      final all = await open(server.token);
      final few = await open(limited['key'] as String);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect('$all', contains('event: hello'));
      expect('$all', contains('"now":"'));
      expect('$all', contains('"id":"${started['id']}"'));
      expect('$all', isNot(contains('"status":"success"')));

      fake.hold!.complete();
      await di.find<BackupEngine>().idle();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final end = '$all'.split('event: run').last;
      expect(end, contains('"status":"success"'));
      expect(end, contains('Uploaded'));
      expect(end, contains('"expected_bytes":null'));
      expect(end, contains('"next_run":"'));

      // a key limited to other configs doesn't see it
      expect('$few', contains('event: hello'));
      expect('$few', isNot(contains('event: run')));

      final unknown = await server.get(
        '/api/workspaces/nope/runs/events',
        headers: server.auth(),
      );
      expect(unknown.statusCode, 404);
    });

    test('Should list the runs newest first, filtered', () async {
      final response = await server.get(
        '$base/runs?status=failed&source_type=postgres',
        headers: server.auth(),
      );
      final runs = jsonDecode(response.body) as List;
      expect(runs, isNotEmpty);
      expect(runs.every((r) => r['status'] == 'failed'), isTrue);
      expect(runs.first.containsKey('log'), isFalse);

      final invalid = await server.get(
        '$base/runs?status=nope',
        headers: server.auth(),
      );
      expect(invalid.statusCode, 400);

      // the last run of one config: what a row of Backups opens
      final configId = runs.first['config_id'];
      final last = jsonDecode(
        (await server.get(
          '$base/runs?config=$configId&limit=1',
          headers: server.auth(),
        )).body,
      ) as List;
      expect(last, hasLength(1));
      expect(last.single['config_id'], configId);
      // not a number: 400; out of 1 to 200: a violation of `limit`
      final notNumber = await server.get(
        '$base/runs?limit=x',
        headers: server.auth(),
      );
      expect(notNumber.statusCode, 400);
      for (final limit in ['0', '201']) {
        final bad = await server.get(
          '$base/runs?limit=$limit',
          headers: server.auth(),
        );
        expect(bad.statusCode, 422);
        expect(jsonDecode(bad.body)['violations'][0]['fieldName'], 'limit');
      }

      // The workspace counts the configs whose last run failed
      final workspaces = jsonDecode(
        (await server.get('/api/workspaces', headers: server.auth())).body,
      ) as List;
      final stats = workspaces.single['stats'];
      expect(stats['sources'], 1);
      expect(stats['destinations'], 1);
      expect(stats['failing'], 2);
      expect(stats['running'], 0);
      expect(stats['last_run_at'], isNotNull);
      // and the sketch of its canvas: its first configs (3 at most), what
      // they connect, and the failing ones among them
      final preview = stats['preview'] as List;
      expect(stats['configs'], greaterThan(WorkspaceStats.previewConfigs));
      expect(preview, hasLength(WorkspaceStats.previewConfigs));
      expect({for (final l in preview) l['source']}, hasLength(1));
      expect(
        preview.where((l) => l['failing'] == true).length,
        lessThanOrEqualTo(stats['failing']),
      );
    });

    test(
      'Should record the check of a run only when its result changes',
      () async {
        Future<List<dynamic>> checks() =>
            getList('$base/events?kind=check&subject=$sourceId');
        final before = (await checks()).length;
        final id = await config(name: 'Checked');
        fake.status = CheckStatus.failed;
        await runToEnd(id);
        await runToEnd(id);
        fake.status = CheckStatus.connected;
        final run = await runToEnd(id);
        await runToEnd(id);

        final list = await checks();
        // whatever the source had before, then: failed (if it changed) and
        // connected again; never the runs that found the same
        expect(list.length - before, inInclusiveRange(1, 2));
        final last = list.first as Map<String, dynamic>;
        expect(last['data']['check']['status'], 'connected');
        expect(last['data']['previous']['status'], 'failed');
        expect(last['actor'], {
          'kind': 'system',
          'id': run['id'],
          'name': 'Checked',
        });
        // its runs, failed in the same second as the last, leave the stats
        await server.delete('$base/configs/$id', headers: server.auth());
      },
    );
  });

  group('Retention', () {
    RunTableData backup(int daysAgo, {String? key, String? id}) => RunTableData(
      id: id ?? 'run_$daysAgo',
      workspaceSlug: 'production',
      configName: 'c',
      sourceName: 's',
      sourceType: SourceType.postgres,
      destinationName: 'd',
      destinationType: DestinationType.s3,
      trigger: RunTrigger.schedule,
      status: RunStatus.success,
      sizeBytes: 1,
      log: '[]',
      destinationId: 'dst_1',
      objectKey: key ?? 'orders/$daysAgo.dump',
      startedAt: DateTime.utc(2026, 12, 31).subtract(Duration(days: daysAgo)),
    );
    final now = DateTime.utc(2026, 12, 31, 1);
    List<String> gone(List<RunTableData> older, {int? last, int? days}) => [
      for (final run in Retention.toDelete(
        older,
        keepLast: last,
        keepDays: days,
        now: now,
        current: 'dst_1/orders/0.dump',
      ))
        run.id,
    ];
    final older = [
      for (final d in [1, 2, 3, 10, 40]) backup(d),
    ];

    test('Should keep everything without a rule', () {
      expect(gone(older), isEmpty);
    });

    test('Should keep the last ones, the newest among them', () {
      expect(gone(older, last: 3), ['run_3', 'run_10', 'run_40']);
      // the newest backup is never deleted
      expect(gone(older, last: 1), hasLength(5));
    });

    test('Should keep the ones of the last days', () {
      expect(gone(older, days: 7), ['run_10', 'run_40']);
    });

    test('Should delete only what both rules leave out', () {
      expect(gone(older, last: 2, days: 30), ['run_40']);
      expect(gone(older, last: 5, days: 2), ['run_40']);
    });

    test('Should count the runs that wrote the same object once', () {
      final same = [
        // written over by the newest one: not a backup of its own
        backup(1, key: 'orders/0.dump'),
        backup(2, key: 'orders/fixed.dump', id: 'run_newer'),
        backup(3, key: 'orders/fixed.dump', id: 'run_older'),
        backup(4),
      ];
      expect(gone(same, last: 2), ['run_4']);
      expect(gone(same, last: 1), ['run_newer', 'run_4']);
    });

    /// Runs [configId] [times] times: each backup a day older than the next.
    Future<List<Map<String, dynamic>>> backups(
      String configId,
      int times,
    ) async {
      final db = di.find<AppDatabase>();
      final runs = <Map<String, dynamic>>[];
      for (var i = times; i > 0; i--) {
        final run = await runToEnd(configId);
        expect(run['status'], 'success', reason: '${run['log']}');
        await (db.update(
          db.runTable,
        )..where((t) => t.id.equals(run['id']))).write(
          RunTableCompanion(
            startedAt: Value(utcNow().subtract(Duration(days: i))),
          ),
        );
        runs.add(run);
      }
      return runs;
    }

    Future<void> retain(String configId, {int? last, int? days}) async {
      final saved = await getJson('$base/configs/$configId');
      final response = await server.put(
        '$base/configs/$configId',
        headers: jsonHeaders(),
        body: jsonEncode({...saved, 'keep_last': last, 'keep_days': days}),
      );
      expect(response.statusCode, 200, reason: response.body);
    }

    List<String> lines(Map<String, dynamic> run) => [
      for (final line in run['log'] as List) line['message'] as String,
    ];

    test('Should delete the backups its retention drops, and say so', () async {
      final id = await config(name: 'Keeps two');
      final old = await backups(id, 3);
      expect((await getJson('$base/configs/$id'))['keep_last'], isNull);
      await retain(id, last: 2);
      // nothing goes until the next backup: the form says how many will
      expect(s3.objects, hasLength(3));
      expect(await getJson('$base/configs/$id/retention?keep_last=2'), {
        'deletes': 2,
      });
      expect(await getJson('$base/configs/$id/retention'), {'deletes': 0});

      final run = await runToEnd(id);
      expect(run['status'], 'success');
      expect(lines(run), contains('Retention: deleted 2 backups'));
      expect(s3.objects.keys, {old[2]['location'], run['location']});
      final first = await getJson('$base/runs/${old[0]['id']}');
      expect(first['deleted_at'], isNotNull);
      expect(first['backup'], 'deleted');
      expect(
        (await getJson('$base/runs/${old[2]['id']}'))['backup'],
        'available',
      );
      expect(run['backup'], 'available');

      final event = (await getList('$base/events?kind=retention&subject=$id'))
          .single;
      expect(event['type'], 'retention.deleted');
      expect(event['actor']['id'], run['id']);
      expect(event['data']['keep_last'], 2);
      expect([
        for (final b in event['data']['backups']) b['location'],
      ], unorderedEquals([old[0]['location'], old[1]['location']]));
    });

    test(
      'Should leave alone the backups of before it knew their object',
      () async {
        final id = await config(name: 'Old backups');
        final old = await backups(id, 2);
        final db = di.find<AppDatabase>();
        await (db.update(
          db.runTable,
        )..where((t) => t.configId.equals(id))).write(
          const RunTableCompanion(
            destinationId: Value(null),
            objectKey: Value(null),
          ),
        );
        await retain(id, last: 1);
        final run = await runToEnd(id);
        expect(lines(run).where((l) => l.startsWith('Retention')), isEmpty);
        expect(s3.objects, hasLength(3));
        expect((await getJson('$base/runs/${old[0]['id']}'))['backup'], 'old');
      },
    );

    test('Should not fail the run when it cannot delete', () async {
      final id = await config(name: 'Cannot delete');
      await backups(id, 2);
      await retain(id, days: 1);
      s3.deniedDeletes = true;
      final run = await runToEnd(id);
      expect(run['status'], 'success');
      expect(
        lines(run).where((l) => l.startsWith('Retention: could not delete')),
        hasLength(1),
      );
      expect(s3.objects, hasLength(3));
      final destination = await getJson('$base/destinations/$destinationId');
      expect(destination['last_check']['permissions']['delete'], 'denied');

      // once it can, the next run deletes them
      s3.deniedDeletes = false;
      final next = await runToEnd(id);
      expect(lines(next), contains('Retention: deleted 2 backups'));
      expect(
        (await getJson(
          '$base/destinations/$destinationId',
        ))['last_check']['permissions']['delete'],
        'allowed',
      );
    });

    test(
      'Should not delete in a bucket the backup was not written to',
      () async {
        final id = await config(name: 'Moved');
        await backups(id, 2);
        await retain(id, last: 1);
        final db = di.find<AppDatabase>();
        await (db.update(
          db.runTable,
        )..where((t) => t.configId.equals(id))).write(
          const RunTableCompanion(location: Value('another-bucket/orders/x')),
        );
        final run = await runToEnd(id);
        expect(lines(run).where((l) => l.startsWith('Retention')), isEmpty);
        expect(s3.requests.where((r) => r.startsWith('DELETE')), isEmpty);
      },
    );
  });

  group('Download', () {
    Future<TestResponse> link(String runId, [Map<String, String>? headers]) =>
        server.post(
          '$base/runs/$runId/download',
          headers: headers ?? jsonHeaders(),
          body: '{}',
        );

    test('Should download a backup once with its link', () async {
      final run = await runToEnd(await config(name: 'Downloaded'));
      // the first backup tells whether the destination can read
      expect(
        (await getJson(
          '$base/destinations/$destinationId',
        ))['last_check']['permissions']['read'],
        'allowed',
      );
      final response = await link(run['id']);
      expect(response.statusCode, 201, reason: response.body);
      final url = response.json['url'] as String;
      expect(url, startsWith('/api/downloads/dl_'));

      // no token: the ticket is the credential
      final file = await server.get(url);
      expect(file.statusCode, 200);
      expect(file.bodyBytes, s3.objects[run['location']]);
      expect(
        file.headers['content-disposition'],
        'attachment; filename="${run['id']}.dump.gz"',
      );
      expect(file.headers['content-length'], '${run['size_bytes']}');
      expect((await server.get(url)).statusCode, 404);
    });

    test('Should refuse a link that expired', () async {
      final run = await runToEnd(await config(name: 'Expired'));
      RunService.linkLife = Duration.zero;
      addTearDown(() => RunService.linkLife = const Duration(seconds: 60));
      final url = (await link(run['id'])).json['url'] as String;
      final file = await server.get(url);
      expect(file.statusCode, 404);
      expect(file.json['code'], 'runs.downloadExpired');
    });

    test('Should refuse the backup of a run that has none (409)', () async {
      fake.failAt = 300;
      final failed = await runToEnd(await config(name: 'No backup'));
      expect(failed.containsKey('backup'), isFalse);
      final response = await link(failed['id']);
      expect(response.statusCode, 409);
      expect(response.json['code'], 'runs.backupUnavailable');
    });

    test('Should say a backup was replaced by a later one', () async {
      final id = (await post('$base/configs', {
        'name': 'Same key',
        'source_id': sourceId,
        'destination_id': destinationId,
        'folder': 'orders',
        'object_key': 'latest',
      }))['id'];
      final first = await runToEnd(id);
      final db = di.find<AppDatabase>();
      await (db.update(
        db.runTable,
      )..where((t) => t.id.equals(first['id']))).write(
        RunTableCompanion(
          startedAt: Value(utcNow().subtract(const Duration(days: 1))),
        ),
      );
      await runToEnd(id);
      expect(
        (await getJson('$base/runs/${first['id']}'))['backup'],
        'replaced',
      );
      expect((await link(first['id'])).statusCode, 409);
    });

    test('Should say a backup deleted by hand is not there', () async {
      final run = await runToEnd(await config(name: 'Deleted by hand'));
      s3.objects.clear();
      final refused = await link(run['id']);
      expect(refused.statusCode, 409);
      expect(refused.json['code'], 'runs.backupMissing');
      expect(refused.json['detail'], contains('no longer in the destination'));
      // remembered: the run says it, and asking again doesn't reach the bucket
      final detail = await getJson('$base/runs/${run['id']}');
      expect(detail['backup'], 'missing');
      expect(detail['missing_at'], isNotNull);
      expect((await link(run['id'])).json['code'], 'runs.backupUnavailable');
    });

    test(
      'Should say when the credentials of the destination do not decrypt',
      () async {
        final run = await runToEnd(await config(name: 'Another key'));
        // as with another SECRETS_ENCRYPTION_KEY: what is stored is not ours
        final db = di.find<AppDatabase>();
        final mine = (await db.select(db.destinationTable).get())
            .firstWhere((d) => d.id == destinationId)
            .secretsEncrypted;
        Future<void> store(String secrets) =>
            (db.update(
              db.destinationTable,
            )..where((t) => t.id.equals(destinationId))).write(
              DestinationTableCompanion(secretsEncrypted: Value(secrets)),
            );
        // the next tests use the same destination
        addTearDown(() => store(mine));
        await store('A' * 64);
        final refused = await link(run['id']);
        expect(refused.statusCode, 409);
        expect(refused.json['code'], 'runs.credentialsUnreadable');
        expect(refused.json['detail'], contains('SECRETS_ENCRYPTION_KEY'));
      },
    );

    test('Should note a destination that cannot read, and refuse', () async {
      final run = await runToEnd(await config(name: 'Cannot read'));
      s3.deniedReads = true;
      // its last check said it could: asking for the link finds out
      final refused = await link(run['id']);
      expect(refused.statusCode, 502);
      expect(refused.json['code'], 'runs.backupUnreadable');
      expect(
        (await getJson('$base/runs/${run['id']}'))['backup'],
        'read_denied',
      );
      expect((await link(run['id'])).statusCode, 409);
      // a later backup finds out it can again
      s3.deniedReads = false;
      final next = await runToEnd(await config(name: 'Can read'));
      expect(next['backup'], 'available');
    });

    test(
      'Should need its own permission, within the configs of a key',
      () async {
        final id = await config(name: 'With a key');
        final other = await runToEnd(await config(name: 'Out of reach'));
        final run = await runToEnd(id);
        Future<Map<String, String>> key(List<String> permissions) async {
          final created = await post('$base/keys', {
            'name': 'ci ${permissions.length}',
            'permissions': permissions,
            'config_ids': [id],
          });
          return {
            'authorization': 'Bearer ${created['key']}',
            'content-type': 'application/json',
          };
        }

        expect((await link(run['id'], await key(['run.get']))).statusCode, 403);
        final allowed = await key(['run.get', 'run.download']);
        expect((await link(run['id'], allowed)).statusCode, 201);
        expect((await link(other['id'], allowed)).statusCode, 404);
      },
    );
  });

  group('Scheduling', () {
    Scheduler scheduler() => di.find<Scheduler>();

    test(
      'Should schedule each enabled config, and drop it when it goes',
      () async {
        final id = await config(name: 'Scheduled');
        final task = scheduler()[BackupEngine.taskName(id)];
        expect(task, isNotNull);
        expect(task!.nextRun, isNotNull);

        final disabled = await config(name: 'Disabled', enabled: false);
        expect(scheduler()[BackupEngine.taskName(disabled)], isNull);
        expect((await getJson('$base/configs/$disabled'))['last_run'], isNull);

        await server.delete('$base/configs/$id', headers: server.auth());
        expect(scheduler()[BackupEngine.taskName(id)], isNull);
      },
    );

    test('Should free a config whose queued run could not start', () async {
      final id = await config(name: 'Queue that breaks');
      final real = di.find<RunTableRepo>();
      di.put<RunTableRepo>(_FailingStart(di.find<AppDatabase>()));
      final engine = BackupEngine();
      di.put<RunTableRepo>(real);
      final saved = (await di.find<ConfigTableRepo>().byId(id))!;

      fake.hold = Completer<void>();
      final first = await engine.runNow(saved);
      final queued = await engine.runNow(saved);
      expect(queued.status, RunStatus.queued);
      fake.hold!.complete();
      fake.hold = null;
      await engine.idle();

      expect((await getJson('$base/runs/${first.id}'))['status'], 'success');
      final failed = await getJson('$base/runs/${queued.id}');
      expect(failed['status'], 'failed');
      expect(failed['error'], contains('disk is full'));
      // the config is free: a new run starts at once
      final again = await engine.runNow(saved);
      expect(again.status, RunStatus.running);
      await engine.idle();
    });

    test('Should fail the runs a stop left half done', () async {
      final db = di.find<AppDatabase>();
      // the multipart upload it had started
      final client = S3Client(
        endpoint: Uri.parse(s3.endpoint),
        region: FakeS3.region,
        bucket: 'backups',
        accessKeyId: FakeS3.accessKeyId,
        secretAccessKey: FakeS3.secretAccessKey,
        pathStyle: true,
      );
      final uploadId = await client.createMultipartUpload('orders/half.dump');
      expect(s3.openUploads, hasLength(1));
      await db
          .into(db.runTable)
          .insert(
            RunTableCompanion.insert(
              id: 'run_interrupted',
              workspaceSlug: 'production',
              configName: 'c',
              sourceName: 's',
              sourceType: SourceType.postgres,
              destinationName: 'd',
              destinationType: DestinationType.s3,
              trigger: RunTrigger.schedule,
              status: RunStatus.running,
              startedAt: DateTime.now().toUtc(),
              configId: const Value(null),
              pendingUpload: Value(
                jsonEncode({
                  'destination': destinationId,
                  'key': 'orders/half.dump',
                  'upload_id': uploadId,
                }),
              ),
            ),
          );
      // What a new start of the service does
      await BackupEngine().start();
      final run = await getJson('$base/runs/run_interrupted');
      expect(run['status'], 'failed');
      expect(run['error'], contains('Interrupted'));
      final row = await (db.select(
        db.runTable,
      )..where((t) => t.id.equals('run_interrupted'))).getSingle();
      expect(row.pendingUpload, isNull);
      // A queued one too: nothing would start it any more
      await db
          .into(db.runTable)
          .insert(
            RunTableCompanion.insert(
              id: 'run_queued',
              workspaceSlug: 'production',
              configName: 'c',
              sourceName: 's',
              sourceType: SourceType.postgres,
              destinationName: 'd',
              destinationType: DestinationType.s3,
              trigger: RunTrigger.api,
              status: RunStatus.queued,
              startedAt: DateTime.now().toUtc(),
            ),
          );
      await BackupEngine().start();
      expect((await getJson('$base/runs/run_queued'))['status'], 'failed');
      // its parts are no longer billed
      expect(s3.openUploads, isEmpty);
      expect(s3.requests.last, startsWith('DELETE /backups/orders/half.dump'));
    });
  });

  group('PostgresSourceDriver.testConnection', () {
    test('Should say plainly that the server refuses TLS', () async {
      // a PostgreSQL without TLS answers `N` to the request for it
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      server.listen(
        (socket) => socket.listen((_) => socket.add('N'.codeUnits)),
      );
      final check = await original.testConnection(
        PostgresSettings(
          host: '127.0.0.1',
          port: server.port,
          database: 'd',
          username: 'u',
          sslMode: 'require',
        ),
        {'password': 'p'},
      );
      await server.close();
      expect(check.status, CheckStatus.failed);
      expect(check.message, startsWith("The server doesn't accept TLS"));
    });
  });

  group('PostgresSourceDriver.dump', () {
    test('Should end with an error when pg_dump is missing', () async {
      env.put('PG_DUMP_PATH', 'pg_dump_that_does_not_exist');
      final settings = PostgresSettings(
        host: 'h',
        database: 'd',
        username: 'u',
      );
      await expectLater(
        original.dump(settings, {'password': 'p'}, 'w').toList(),
        throwsA(isA<DumpException>()),
      );
    });
  });
}
