import 'package:drift/drift.dart';
import 'package:service/dumpling.dart';

class AlertTableRepo {
  final AppDatabase _db;

  AlertTableRepo(this._db);

  /// The alerts of [workspace], in their order.
  Future<List<AlertTableData>> getAll(String workspace) =>
      (_db.select(_db.alertTable)
            ..where((tbl) => tbl.workspaceSlug.equals(workspace))
            ..orderBy([
              (tbl) => OrderingTerm.asc(tbl.position),
              (tbl) => OrderingTerm.asc(tbl.createdAt),
            ]))
          .get();

  /// The alert [id] of [workspace]: one of another workspace is not found.
  Future<AlertTableData?> get(String workspace, String id) =>
      (_db.select(_db.alertTable)..where(
            (tbl) => tbl.workspaceSlug.equals(workspace) & tbl.id.equals(id),
          ))
          .getSingleOrNull();

  Future<void> insert({
    required String id,
    required String workspace,
    required String name,
    required AlertType type,
    required String settings,
    required String secretsEncrypted,
    bool enabled = true,
  }) async {
    await _db
        .into(_db.alertTable)
        .insert(
          AlertTableCompanion.insert(
            id: id,
            workspaceSlug: workspace,
            name: name,
            type: type,
            settings: settings,
            secretsEncrypted: secretsEncrypted,
            enabled: Value(enabled),
            position: Value(await _next(workspace)),
          ),
        );
  }

  /// Replaces the name, type and settings.
  Future<void> update({
    required String id,
    required String name,
    required AlertType type,
    required String settings,
    required String secretsEncrypted,
  }) async {
    await (_db.update(_db.alertTable)..where((tbl) => tbl.id.equals(id))).write(
      AlertTableCompanion(
        name: Value(name),
        type: Value(type),
        settings: Value(settings),
        secretsEncrypted: Value(secretsEncrypted),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> setEnabled(String id, bool enabled) async {
    await (_db.update(_db.alertTable)..where((tbl) => tbl.id.equals(id))).write(
      AlertTableCompanion(enabled: Value(enabled), updatedAt: Value(utcNow())),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.alertTable)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// Saves the order of [ids], the first at 0: the ones of a workspace, all of
  /// them, checked by the caller.
  Future<void> reorder(List<String> ids) async {
    await _db.batch((batch) {
      for (final (i, id) in ids.indexed) {
        batch.update(
          _db.alertTable,
          AlertTableCompanion(position: Value(i)),
          where: (tbl) => tbl.id.equals(id),
        );
      }
    });
  }

  /// The position after the last one of [workspace]: where a new one goes.
  Future<int> _next(String workspace) async {
    final last = _db.alertTable.position.max();
    final row =
        await (_db.selectOnly(_db.alertTable)
              ..addColumns([last])
              ..where(_db.alertTable.workspaceSlug.equals(workspace)))
            .getSingle();
    final value = row.read(last);
    return value == null ? 0 : value + 1;
  }
}
