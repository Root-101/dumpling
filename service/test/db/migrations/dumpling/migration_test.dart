// The schema checks come from `fvm dart run drift_dev make-migrations`; each
// step gets its own test with data below.
@TestOn('vm')
library;

import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:service/db/database.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  // Every older version migrated to every newer one ends with the same schema
  // as a new database of that version
  group('Schema of every migration', () {
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test(
    'v1 → v2: the workspaces keep their data, and alerts can be saved',
    () async {
      const created = 1764000000;
      const workspace = v1.WorkspaceData(
        slug: 'production',
        name: 'Production',
        description: 'The live databases',
        defaultSchedule: '0 3 * * *',
        defaultCompression: 'gzip',
        defaultObjectKey: '{db}/{yyyy}-{MM}-{dd}',
        createdAt: created,
        updatedAt: created,
      );
      await verifier.testWithDataIntegrity(
        oldVersion: 1,
        newVersion: 2,
        createOld: v1.DatabaseAtV1.new,
        createNew: v2.DatabaseAtV2.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) => batch.insert(oldDb.workspace, workspace),
        validateItems: (newDb) async {
          final rows = await newDb.select(newDb.workspace).get();
          expect(rows.single.toJson(), workspace.toJson());
          expect(await newDb.select(newDb.alert).get(), isEmpty);
          await newDb
              .into(newDb.alert)
              .insert(
                v2.AlertCompanion.insert(
                  id: 'alr_1',
                  workspaceSlug: 'production',
                  name: 'ops',
                  type: 'webhook',
                  settings: '{}',
                  secretsEncrypted: 'x',
                ),
              );
          final alert = await newDb.select(newDb.alert).getSingle();
          expect(alert.enabled, 1);
          expect(alert.position, 0);
        },
      );
    },
  );

  test(
    'v2 → v3: the runs keep their data, without a backup to delete or download',
    () async {
      const created = 1764000000;
      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 3,
        createOld: v2.DatabaseAtV2.new,
        createNew: v3.DatabaseAtV3.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) => batch
          ..insert(
            oldDb.workspace,
            v2.WorkspaceCompanion.insert(
              slug: 'production',
              name: 'Production',
              defaultSchedule: '0 3 * * *',
              defaultCompression: 'gzip',
              defaultObjectKey: '{db}/{yyyy}-{MM}-{dd}',
            ),
          )
          ..insert(
            oldDb.run,
            v2.RunCompanion.insert(
              id: 'run_1',
              workspaceSlug: 'production',
              configName: 'Orders nightly',
              sourceName: 'orders-db',
              sourceType: 'postgres',
              destinationName: 'bucket',
              destinationType: 's3',
              trigger: 'schedule',
              status: 'success',
              location: const Value('backups/orders/x.dump.gz'),
              startedAt: created,
            ),
          ),
        validateItems: (newDb) async {
          final run = await newDb.select(newDb.run).getSingle();
          expect(run.location, 'backups/orders/x.dump.gz');
          expect(run.startedAt, created);
          // an old run is never deleted nor downloaded
          expect(run.destinationId, isNull);
          expect(run.objectKey, isNull);
          expect(run.deletedAt, isNull);
        },
      );
    },
  );

  test('v3 → v4: the runs keep their backup, none of them missing', () async {
    const created = 1764000000;
    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) => batch
        ..insert(
          oldDb.workspace,
          v3.WorkspaceCompanion.insert(
            slug: 'production',
            name: 'Production',
            defaultSchedule: '0 3 * * *',
            defaultCompression: 'gzip',
            defaultObjectKey: '{db}/{yyyy}-{MM}-{dd}',
          ),
        )
        ..insert(
          oldDb.run,
          v3.RunCompanion.insert(
            id: 'run_1',
            workspaceSlug: 'production',
            configName: 'Orders nightly',
            sourceName: 'orders-db',
            sourceType: 'postgres',
            destinationName: 'bucket',
            destinationType: 's3',
            trigger: 'schedule',
            status: 'success',
            location: const Value('backups/orders/x.dump.gz'),
            startedAt: created,
            destinationId: const Value('dst_1'),
            objectKey: const Value('orders/x.dump.gz'),
          ),
        ),
      validateItems: (newDb) async {
        final run = await newDb.select(newDb.run).getSingle();
        expect(run.destinationId, 'dst_1');
        expect(run.objectKey, 'orders/x.dump.gz');
        expect(run.missingAt, isNull);
      },
    );
  });

  test(
    'v4 → v5: the workspaces and runs keep their data, and events can be saved',
    () async {
      const created = 1764000000;
      await verifier.testWithDataIntegrity(
        oldVersion: 4,
        newVersion: 5,
        createOld: v4.DatabaseAtV4.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) => batch
          ..insert(
            oldDb.workspace,
            v4.WorkspaceCompanion.insert(
              slug: 'production',
              name: 'Production',
              defaultSchedule: '0 3 * * *',
              defaultCompression: 'gzip',
              defaultObjectKey: '{db}/{yyyy}-{MM}-{dd}',
            ),
          )
          ..insert(
            oldDb.run,
            v4.RunCompanion.insert(
              id: 'run_1',
              workspaceSlug: 'production',
              configName: 'Orders nightly',
              sourceName: 'orders-db',
              sourceType: 'postgres',
              destinationName: 'bucket',
              destinationType: 's3',
              trigger: 'schedule',
              status: 'success',
              startedAt: created,
            ),
          ),
        validateItems: (newDb) async {
          expect((await newDb.select(newDb.run).getSingle()).id, 'run_1');
          await newDb
              .into(newDb.event)
              .insert(
                v5.EventCompanion.insert(
                  id: 'evt_1',
                  workspaceSlug: 'production',
                  kind: 'change',
                  type: 'workspace.updated',
                  actorKind: 'admin',
                  actorName: 'admin',
                  subjectType: 'workspace',
                  subjectId: 'production',
                  subjectName: 'Production',
                  createdAt: created,
                ),
              );
          final event = await newDb.select(newDb.event).getSingle();
          expect(event.data, '{}');
        },
      );
    },
  );
}
