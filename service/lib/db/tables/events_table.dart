import 'package:drift/drift.dart';
import 'package:service/dumpling.dart';

/// What happened in a workspace, for its Activity: a change, a connection
/// check, an alert sent, the backups a retention deleted. It keeps the names
/// of who did it and what it was about: the feed stays readable after they
/// change or go. Kept `KEEP_ACTIVITY_FOR` ([EventService.keepFor]).
///
/// Listed by workspace, newest first (by rowid: two events of one second keep
/// their order).
@TableIndex(
  name: 'event_workspace_created',
  columns: {#workspaceSlug, #createdAt},
)
class EventTable extends Table {
  @override
  String get tableName => 'event';

  /// `evt_` and 16 random characters.
  TextColumn get id => text()();

  /// Deleting the workspace deletes its events.
  TextColumn get workspaceSlug =>
      text().references(WorkspaceTable, #slug, onDelete: KeyAction.cascade)();

  TextColumn get kind => textEnum<EventKind>()();

  /// What happened: `source.updated`, `source.checked`, `alert.sent`…
  TextColumn get type => text()();

  TextColumn get actorKind => textEnum<ActorKind>()();

  /// The API key, or the run for [ActorKind.system]; null for the admin.
  TextColumn get actorId => text().nullable()();

  /// The admin's user, the key's name, or the config of the run.
  TextColumn get actorName => text()();

  TextColumn get subjectType => textEnum<SubjectType>()();

  TextColumn get subjectId => text()();

  TextColumn get subjectName => text()();

  /// JSON: the fields that changed, the check, the send… (see [EventModel]).
  /// Never a secret.
  TextColumn get data => text().withDefault(const Constant('{}'))();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
