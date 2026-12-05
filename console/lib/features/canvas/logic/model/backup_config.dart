import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// One connection source → destination (folder), with its schedule. Either
/// end can be missing: orphans are allowed while editing, and dropped on save
class BackupConfig {
  final String id;

  /// null: not connected yet (or its wire was removed)
  final String? sourceId;
  final String? destinationId;

  /// The folder it writes to (`orders`); null: the root of the bucket
  final String? folderId;
  final Offset pos;
  final String name;

  /// Cron in UTC. A new config starts with the default of the workspace; null:
  /// the service fills it in on save. The same for [compression] and
  /// [objectKey]
  final String? schedule;
  final String? compression;
  final String? objectKey;
  final bool enabled;

  /// Its retention: after a backup that succeeds, the older ones neither
  /// among the last [keepLast] nor of the last [keepDays] days are deleted.
  /// Both null: every backup is kept
  final int? keepLast;
  final int? keepDays;

  /// From the service: null while it is disabled or not saved yet
  final DateTime? nextRun;

  /// Null until it runs
  final LastRun? lastRun;

  const BackupConfig({
    required this.id,
    required this.sourceId,
    required this.destinationId,
    required this.folderId,
    required this.pos,
    required this.name,
    this.schedule,
    this.compression,
    this.objectKey,
    this.enabled = true,
    this.keepLast,
    this.keepDays,
    this.nextRun,
    this.lastRun,
  });

  BackupConfig copyWith({
    Offset? pos,
    String? Function()? sourceId,
    String? Function()? destinationId,
    String? Function()? folderId,
    String? name,
    String? Function()? schedule,
    String? compression,
    String? Function()? objectKey,
    bool? enabled,
    int? Function()? keepLast,
    int? Function()? keepDays,
    LastRun? lastRun,
    DateTime? Function()? nextRun,
  }) => BackupConfig(
    id: id,
    sourceId: sourceId != null ? sourceId() : this.sourceId,
    destinationId: destinationId != null ? destinationId() : this.destinationId,
    folderId: folderId != null ? folderId() : this.folderId,
    pos: pos ?? this.pos,
    name: name ?? this.name,
    schedule: schedule != null ? schedule() : this.schedule,
    compression: compression ?? this.compression,
    objectKey: objectKey != null ? objectKey() : this.objectKey,
    enabled: enabled ?? this.enabled,
    keepLast: keepLast != null ? keepLast() : this.keepLast,
    keepDays: keepDays != null ? keepDays() : this.keepDays,
    // what the service computed is stale once the schedule changes
    nextRun: nextRun != null
        ? nextRun()
        : schedule != null || enabled != null
        ? null
        : this.nextRun,
    lastRun: lastRun ?? this.lastRun,
  );

  bool get hasRetention => keepLast != null || keepDays != null;

  /// `7 · 30 d`, next to its schedule; null without retention
  String? get retentionShort => hasRetention
      ? [?keepLast?.toString(), if (keepDays != null) '$keepDays d'].join(' · ')
      : null;

  /// `Last 7 backups · 30 days`, or `Off`
  String get retentionLabel {
    final t = app.intl.canvas.inspector;
    return hasRetention
        ? [
            if (keepLast != null) t.retentionLast(n: keepLast!),
            if (keepDays != null) t.retentionDays(n: keepDays!),
          ].join(' · ')
        : t.retentionNone;
  }
}
