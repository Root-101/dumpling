import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:service/dumpling.dart';

class EventTableRepo {
  final AppDatabase _db;

  EventTableRepo(this._db);

  Future<EventTableData> insert(String id, NewEvent event, DateTime at) => _db
      .into(_db.eventTable)
      .insertReturning(
        EventTableCompanion.insert(
          id: id,
          workspaceSlug: event.workspace,
          kind: event.kind,
          type: event.type,
          actorKind: event.actor.kind,
          actorId: Value(event.actor.id),
          actorName: event.actor.name,
          subjectType: event.subjectType,
          subjectId: event.subjectId,
          subjectName: event.subjectName,
          data: Value(jsonEncode(event.data)),
          createdAt: at,
        ),
      );

  /// The events of [workspace], newest first, at most [limit]; with [before]
  /// (an event's id), only older ones. [hidden]: subjects left out.
  Future<List<EventTableData>> getAll(
    String workspace, {
    EventKind? kind,
    ActorKind? actor,
    SubjectType? subjectType,
    String? subjectId,
    String? before,
    Set<SubjectType> hidden = const {},
    int limit = 100,
  }) async {
    final rowid = _db.eventTable.rowId;
    final cursor = before == null
        ? null
        : await (_db.selectOnly(_db.eventTable)
                ..addColumns([rowid])
                ..where(
                  _db.eventTable.id.equals(before) &
                      _db.eventTable.workspaceSlug.equals(workspace),
                ))
              .map((row) => row.read(rowid))
              .getSingleOrNull();
    return (_db.select(_db.eventTable)
          ..where((tbl) {
            Expression<bool> where = tbl.workspaceSlug.equals(workspace);
            if (kind != null) where &= tbl.kind.equalsValue(kind);
            if (actor != null) where &= tbl.actorKind.equalsValue(actor);
            if (subjectType != null) {
              where &= tbl.subjectType.equalsValue(subjectType);
            }
            if (subjectId != null) where &= tbl.subjectId.equals(subjectId);
            if (hidden.isNotEmpty) {
              where &= tbl.subjectType.isInValues(hidden).not();
            }
            if (before != null) {
              // an unknown cursor: nothing older
              where &= cursor == null
                  ? const Constant(false)
                  : tbl.rowId.isSmallerThanValue(cursor);
            }
            return where;
          })
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.rowId)])
          ..limit(limit))
        .get();
  }

  /// The last event of [kind] of each subject of [workspace] that has one,
  /// by subject id.
  Future<Map<String, EventTableData>> lastBySubject(
    String workspace,
    EventKind kind,
  ) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM event e WHERE workspace_slug = ? AND kind = ? '
          'AND rowid = (SELECT MAX(rowid) FROM event '
          'WHERE subject_id = e.subject_id AND kind = e.kind)',
          variables: [
            Variable.withString(workspace),
            Variable.withString(kind.name),
          ],
          readsFrom: {_db.eventTable},
        )
        .get();
    return {
      for (final row in rows)
        row.read<String>('subject_id'): await _db.eventTable.mapFromRow(row),
    };
  }

  /// Deletes the events older than [cutoff]; returns how many.
  Future<int> deleteBefore(DateTime cutoff) => (_db.delete(
    _db.eventTable,
  )..where((tbl) => tbl.createdAt.isSmallerThanValue(cutoff))).go();
}
