import 'dart:convert';

import 'package:service/dumpling.dart';

/// Its schedule, Run now of the console, or a request with an API key.
enum RunTrigger { schedule, manual, api }

/// [queued]: waiting for the run of its config in progress to end.
enum RunStatus { queued, running, success, failed }

/// A line of the log of a run: technical, in English, like the tools it runs.
class RunLogLine {
  final DateTime at;
  final String message;

  RunLogLine(this.at, this.message);

  factory RunLogLine.fromJson(Map<String, dynamic> json) => RunLogLine(
    DateTime.parse(json['at'] as String),
    json['message'] as String,
  );

  Map<String, Object?> toJson() => {'at': at.toJsonDate(), 'message': message};
}

class RunModel {
  final RunTableData row;

  /// With [withLog], the lines of its log too (only the detail has them).
  final bool withLog;

  /// What can be done with its file (only the detail says it).
  final BackupState? backup;

  RunModel(this.row, {this.withLog = false, this.backup});

  Map<String, Object?> toJson() => {
    'id': row.id,
    'workspace': row.workspaceSlug,
    'config_id': row.configId,
    'config_name': row.configName,
    'source_name': row.sourceName,
    'source_type': row.sourceType.name,
    'destination_name': row.destinationName,
    'destination_type': row.destinationType.name,
    'trigger': row.trigger.name,
    'status': row.status.name,
    'label': row.label,
    'key_id': row.keyId,
    'key_name': row.keyName,
    'location': row.location,
    'destination_id': row.destinationId,
    'object_key': row.objectKey,
    'deleted_at': row.deletedAt?.toJsonDate(),
    'missing_at': row.missingAt?.toJsonDate(),
    'backup': ?backup?.json,
    'size_bytes': row.sizeBytes,
    'error': row.error,
    'started_at': row.startedAt.toJsonDate(),
    'finished_at': row.finishedAt?.toJsonDate(),
    // A run cut by a stop has no measure: the times give it to the second
    'duration_ms':
        row.durationMs ??
        row.finishedAt?.difference(row.startedAt).inMilliseconds,
    if (withLog) 'log': jsonDecode(row.log),
  };
}
