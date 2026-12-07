import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:service/dumpling.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

import 'database.steps.dart';

part 'database.g.dart';

// Generate the code with: fvm dart run build_runner build
// The tables are in tables/, one file per feature. A change of them bumps
// [schemaVersion], runs `fvm dart run drift_dev make-migrations` (a snapshot
// per version in drift_schemas/, database.steps.dart and the tests in
// test/db/migrations/) and adds its step to [migration], as
// `onUpgrade: stepByStep(from1To2: (m, schema) async {…})`. A published step
// is never edited: a mistake is fixed by a new step.

@DriftDatabase(
  tables: [
    RunTable,
    AlertTable,
    ApiKeyTable,
    ConfigTable,
    DestinationFolderTable,
    DestinationTable,
    EventTable,
    SourceTable,
    WorkspaceTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// 1 is the schema of 0.1.6 to 0.2.0.
  @override
  int get schemaVersion => 5;

  /// One step per version, run in order from the version of the file. Each
  /// step only sees the schema of its own version.
  ///
  /// SQLite leaves the foreign keys off unless asked, on every connection:
  /// without them deleting a workspace would leave its sources behind.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      // 0.2.0 → the alerts
      from1To2: (m, schema) async {
        await m.createTable(schema.alert);
      },
      // 0.4.0 → the retention of a config, and what deletes or downloads the
      // backup of a run
      from2To3: (m, schema) async {
        await m.addColumn(schema.config, schema.config.keepLast);
        await m.addColumn(schema.config, schema.config.keepDays);
        await m.addColumn(schema.run, schema.run.destinationId);
        await m.addColumn(schema.run, schema.run.objectKey);
        await m.addColumn(schema.run, schema.run.deletedAt);
      },
      // 0.4.0 → a backup that is no longer in its destination
      from3To4: (m, schema) async {
        await m.addColumn(schema.run, schema.run.missingAt);
      },
      // 0.5.0 → the activity of each workspace
      from4To5: (m, schema) async {
        await m.createTable(schema.event);
        await m.createIndex(schema.eventWorkspaceCreated);
      },
    ),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  static const String fileName = 'dumpling.sqlite';

  /// Whether SQLite answers: the check of the health route.
  Future<bool> ping() async {
    try {
      await customSelect('SELECT 1').get();
      return true;
    } catch (e, stackTrace) {
      logger.error('Health check failed', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  static String get defaultPath => p.join(env.dataPath, fileName);

  static QueryExecutor _openConnection() {
    final file = File(defaultPath);
    // SQLite creates the file but not its folder
    file.parent.createSync(recursive: true);
    return NativeDatabase.createInBackground(file, setup: _setUp);
  }

  /// WAL with `synchronous=NORMAL` (like feather-io): readers don't wait for a
  /// writer, and a crash of the process loses nothing.
  static void _setUp(Database database) {
    database
      ..execute('PRAGMA journal_mode = WAL')
      ..execute('PRAGMA synchronous = NORMAL');
  }
}
