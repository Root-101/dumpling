import 'package:drift/drift.dart';
import 'package:service/dumpling.dart';

/// Who is told when a backup of a workspace fails, and how. What it sends
/// and where is JSON ([AlertSettings]), so a new type needs no new columns;
/// the secrets go encrypted apart.
class AlertTable extends Table {
  @override
  String get tableName => 'alert';

  /// `alr_` and 16 random characters.
  TextColumn get id => text()();

  /// Deleting the workspace deletes its alerts.
  TextColumn get workspaceSlug =>
      text().references(WorkspaceTable, #slug, onDelete: KeyAction.cascade)();

  TextColumn get name => text()();

  TextColumn get type => textEnum<AlertType>()();

  /// [AlertSettings.stored]: never a secret.
  TextColumn get settings => text()();

  /// The secrets as JSON (`{"url": …}`), encrypted with [SecretCipher] bound
  /// to [id].
  TextColumn get secretsEncrypted => text()();

  /// A disabled alert keeps everything but sends nothing.
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  /// Its place in the list, set by hand (dragging); new ones go last.
  IntColumn get position => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
