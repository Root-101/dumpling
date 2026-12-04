import 'package:service/dumpling.dart';

/// What an alert says, already written: the drivers only send it.
class AlertContent {
  static const String defaultSubject = 'Backup failed: {config}';
  static const String defaultMessage =
      'Backup failed: {config} ({source} → {destination}) · {error}';

  static const int maxSubjectLength = 200;
  static const int maxMessageLength = 2000;

  /// The most of a message that is sent: the error of a run can be as long
  /// as [maxServerText], and Discord refuses over 2000 characters.
  static const int maxSentLength = 1800;

  /// What a template can name in braces (`{config}`).
  static const List<String> placeholders = [
    'workspace',
    'config',
    'source',
    'destination',
    'error',
    'run_id',
    'started_at',
    'duration',
  ];

  /// One line: the subject of an email.
  final String subject;
  final String message;

  /// What happened, for the types that send data (a webhook): `event`, and
  /// what it is about.
  final Map<String, Object?> data;

  AlertContent({
    required this.subject,
    required this.message,
    required this.data,
  });

  /// [run], which failed, told with the templates of [settings].
  factory AlertContent.failedRun(AlertSettings settings, RunTableData run) {
    final values = valuesOf(run);
    return AlertContent(
      subject: _oneLine(render(settings.subject ?? defaultSubject, values)),
      message: _clip(render(settings.message ?? defaultMessage, values)),
      data: {
        'event': 'run.failed',
        'workspace': run.workspaceSlug,
        'run': RunModel(run),
      },
    );
  }

  /// The fixed message of a test, in the language of the request.
  factory AlertContent.test(String workspace) => AlertContent(
    subject: intl.alerts.test.subject,
    message: intl.alerts.test.message(workspace: workspace),
    data: {'event': 'test', 'workspace': workspace},
  );

  /// The value of each of the [placeholders] for [run].
  static Map<String, String> valuesOf(RunTableData run) {
    final ms =
        run.durationMs ??
        run.finishedAt?.difference(run.startedAt).inMilliseconds;
    return {
      'workspace': run.workspaceSlug,
      'config': run.configName,
      'source': run.sourceName,
      'destination': run.destinationName,
      'error': run.error ?? '',
      'run_id': run.id,
      'started_at': run.startedAt.toJsonDate(),
      'duration': ms == null ? '' : '${(ms / 1000).round()} s',
    };
  }

  static final RegExp _placeholder = RegExp(r'\{(\w+)\}');

  /// The first `{name}` of [template] that is not one of [placeholders].
  static String? unknownIn(String template) => _placeholder
      .allMatches(template)
      .map((m) => m.group(1)!)
      .where((name) => !placeholders.contains(name))
      .firstOrNull;

  /// [template] with its placeholders filled in.
  static String render(String template, Map<String, String> values) => template
      .replaceAllMapped(_placeholder, (m) => values[m.group(1)] ?? m.group(0)!);

  // A value (the error of a server) must not add lines to a header
  static String _oneLine(String text) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return line.length <= maxSubjectLength
        ? line
        : '${line.substring(0, maxSubjectLength)}…';
  }

  static String _clip(String text) => text.length <= maxSentLength
      ? text
      : '${text.substring(0, maxSentLength)}…';
}
