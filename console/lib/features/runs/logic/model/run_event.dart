import 'package:console/app_exporter.dart';

/// What the service says while the runs of a workspace are followed: its
/// time and, but in the greeting, a run as it is right now
class RunEvent {
  /// The time of the service when it sent it
  final DateTime now;

  /// Null in the greeting that opens the stream
  final RunModel? run;

  /// When the config of [run] runs next; null while it is disabled
  final DateTime? nextRun;

  const RunEvent({required this.now, this.run, this.nextRun});

  factory RunEvent.fromJson(Map<String, dynamic> json) {
    final run = json['run'];
    final next = json['next_run'];
    return RunEvent(
      now: DateTime.parse(json['now']),
      run: run == null ? null : RunModel.fromJson(run),
      nextRun: next == null ? null : DateTime.parse(next),
    );
  }
}
