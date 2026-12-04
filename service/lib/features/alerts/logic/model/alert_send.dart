import 'package:service/dumpling.dart';

/// How the last thing an alert sent went: a test or a failed run. Kept in
/// memory by [AlertService], so a restart forgets it.
class AlertSend {
  final bool sent;

  /// Why it could not be sent; never the URL or a password.
  final String? message;

  /// A test, not a failed run.
  final bool test;
  final int durationMs;
  final DateTime sentAt;

  AlertSend({
    required this.sent,
    String? message,
    required this.test,
    required this.durationMs,
    required this.sentAt,
  }) : message = message == null ? null : clipText(message);

  Map<String, Object?> toJson() => {
    'status': sent ? 'sent' : 'failed',
    'message': message,
    'test': test,
    'duration_ms': durationMs,
    'sent_at': sentAt.toJsonDate(),
  };
}
