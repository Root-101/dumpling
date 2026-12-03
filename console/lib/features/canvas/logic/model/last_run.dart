import 'package:console/app_exporter.dart';

/// The last run of a config
class LastRun {
  final String id;
  final RunStatus status;
  final DateTime startedAt;
  final int? sizeBytes;
  final String? error;

  /// Only while it is followed live (see [RunModel.progress])
  final double? progress;

  const LastRun({
    required this.id,
    required this.status,
    required this.startedAt,
    this.sizeBytes,
    this.error,
    this.progress,
  });

  /// [run] as the last run of its config
  LastRun.of(RunModel run)
    : this(
        id: run.id,
        status: run.status,
        startedAt: run.startedAt,
        sizeBytes: run.sizeBytes,
        error: run.error,
        progress: run.progress,
      );

  factory LastRun.fromJson(Map<String, dynamic> json) => LastRun(
    id: json['id'],
    status: RunStatus.values.byName(json['status']),
    startedAt: DateTime.parse(json['started_at']),
    sizeBytes: json['size_bytes'],
    error: json['error'],
  );

  /// [progress] as a whole percentage, for `~63 %`
  int? get percent => switch (progress) {
    final p? => (p * 100).round(),
    null => null,
  };

  /// Queued or running: not ended yet
  bool get running => status == RunStatus.running || status == RunStatus.queued;
}
