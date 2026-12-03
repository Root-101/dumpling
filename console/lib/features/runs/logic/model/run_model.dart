import 'package:console/app_exporter.dart';

/// A backup that ran (or runs): the names of its config, source and
/// destination are those it had then
class RunModel {
  final String id;

  /// Null once its config was deleted
  final String? configId;
  final String configName;
  final String sourceName;
  final String sourceType;
  final String destinationName;
  final String destinationType;

  /// `schedule`, `manual` (Run now) or `api` (a request with an API key)
  final String trigger;
  final RunStatus status;

  /// Where the file went (`s3://bucket/key`); null before the dump starts
  final String? location;
  final int? sizeBytes;
  final String? error;
  final DateTime startedAt;
  final DateTime? finishedAt;

  /// Measured by the service; the times above are kept to the second
  final int? durationMs;

  /// What the request that started it sent (`v1.4.2`), if any
  final String? label;

  /// The API key that started it, by the name it had then
  final String? keyName;

  /// In the detail of a run and, as far as it got, while it is followed live;
  /// null in the list
  final List<RunLogLine>? log;

  /// Only while it is followed live: the size of the last run of its config
  /// that succeeded, if any
  final int? expectedBytes;

  const RunModel({
    required this.id,
    required this.configId,
    required this.configName,
    required this.sourceName,
    required this.sourceType,
    required this.destinationName,
    required this.destinationType,
    required this.trigger,
    required this.status,
    required this.startedAt,
    this.location,
    this.sizeBytes,
    this.error,
    this.finishedAt,
    this.durationMs,
    this.label,
    this.keyName,
    this.log,
    this.expectedBytes,
  });

  factory RunModel.fromJson(Map<String, dynamic> json) {
    final finished = json['finished_at'];
    final log = json['log'] as List?;
    return RunModel(
      id: json['id'],
      configId: json['config_id'],
      configName: json['config_name'],
      sourceName: json['source_name'],
      sourceType: json['source_type'],
      destinationName: json['destination_name'],
      destinationType: json['destination_type'],
      trigger: json['trigger'],
      status: RunStatus.values.byName(json['status']),
      location: json['location'],
      sizeBytes: json['size_bytes'],
      error: json['error'],
      startedAt: DateTime.parse(json['started_at']),
      finishedAt: finished == null ? null : DateTime.parse(finished),
      durationMs: json['duration_ms'],
      label: json['label'],
      keyName: json['key_name'],
      log: log?.map((e) => RunLogLine.fromJson(e)).toList(),
      expectedBytes: json['expected_bytes'],
    );
  }

  /// The bytes written, null when nothing was: a run that failed connecting
  /// comes with 0, which is no size
  int? get written => (sizeBytes ?? 0) > 0 ? sizeBytes : null;

  /// Queued or running: not ended yet
  bool get running => status == RunStatus.running || status == RunStatus.queued;

  /// How far a run in progress is (0 to 0.99), measured against the last one
  /// that succeeded: an estimate, the database may have grown. Null when
  /// there is nothing to measure against, and once it wrote more than that
  /// one: the estimate was wrong, and a full bar would say it is ending
  double? get progress {
    final expected = expectedBytes ?? 0;
    final size = sizeBytes ?? 0;
    if (status != RunStatus.running || expected <= 0 || size >= expected) {
      return null;
    }
    return (size / expected).clamp(0, 0.99).toDouble();
  }

  /// [progress] as a whole percentage, for `~63 %`
  int? get percent => switch (progress) {
    final p? => (p * 100).round(),
    null => null,
  };

  bool get manual => trigger == 'manual';

  bool get byApi => trigger == 'api';

  /// `By schedule`, `Manual` or `API · deploy-key`
  String get startedBy => byApi
      ? [app.intl.runs.api, ?keyName].join(' · ')
      : manual
      ? app.intl.runs.manual
      : app.intl.runs.scheduled;

  Duration? get duration => durationMs != null
      ? Duration(milliseconds: durationMs!)
      : finishedAt?.difference(startedAt);

  /// Connect, then dump and upload (one stream), read from the lines the
  /// service writes. While it runs there is no log yet (written at the end):
  /// bytes uploaded mean it got past connecting
  List<RunStep> get steps {
    final lines = log ?? const <RunLogLine>[];
    RunLogLine? find(String start) =>
        lines.where((l) => l.message.startsWith(start)).firstOrNull;
    final checking = find('Checking the connection');
    final connected = find('Connected:');
    final dumping = find('Dumping into');
    final uploaded = find('Uploaded');
    final failure = find('Failed:');
    Duration? between(RunLogLine? a, RunLogLine? b) =>
        a == null || b == null ? null : b.at.difference(a.at);

    switch (status) {
      case RunStatus.queued:
        return const [
          RunStep(RunStepState.waiting),
          RunStep(RunStepState.waiting),
        ];
      case RunStatus.success:
        return [
          RunStep(RunStepState.done, between(checking, connected)),
          RunStep(RunStepState.done, between(dumping, uploaded)),
        ];
      case RunStatus.running:
        final pastConnect = connected != null || (sizeBytes ?? 0) > 0;
        return pastConnect
            ? const [RunStep(RunStepState.done), RunStep(RunStepState.running)]
            : const [
                RunStep(RunStepState.running),
                RunStep(RunStepState.waiting),
              ];
      case RunStatus.failed:
        return connected == null
            ? [
                RunStep(RunStepState.failed, between(checking, failure)),
                const RunStep(RunStepState.skipped),
              ]
            : [
                RunStep(RunStepState.done, between(checking, connected)),
                RunStep(RunStepState.failed, between(dumping, failure)),
              ];
    }
  }

  /// The log as text, to copy: one `time  message` per line
  String get logText => [
    for (final line in log ?? const <RunLogLine>[])
      '${line.at.toUtc().toIso8601String()}  ${line.message}',
  ].join('\n');
}
