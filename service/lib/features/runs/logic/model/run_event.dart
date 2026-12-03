import 'package:service/dumpling.dart';

/// A run as it is right now, published by the [BackupEngine] on each change:
/// queued, started, a line of its log, the bytes so far, ended.
class RunEvent {
  /// While it runs, [RunTableData.sizeBytes] is what the dump gave so far
  /// (the database only has the parts already uploaded).
  final RunTableData run;

  /// The lines written so far: the database gets them when the run ends.
  final List<RunLogLine> log;

  /// The size of the last run of its config that succeeded, to estimate how
  /// far this one is; null when none did.
  final int? expectedBytes;

  /// When its config runs next, or null while it is disabled.
  final DateTime? nextRun;

  RunEvent(this.run, {this.log = const [], this.expectedBytes, this.nextRun});

  bool get ended =>
      run.status != RunStatus.queued && run.status != RunStatus.running;

  /// [now] is the clock of the service: the console counts with it, not with
  /// its own.
  Map<String, Object?> toJson() => {
    'now': utcNow().toJsonDate(),
    'next_run': nextRun?.toJsonDate(),
    'run': {
      ...RunModel(run).toJson(),
      'log': [for (final line in log) line.toJson()],
      'expected_bytes': expectedBytes,
    },
  };
}
