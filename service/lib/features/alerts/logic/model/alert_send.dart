import 'package:service/dumpling.dart';

/// How something an alert sent went: a test or a failed run. Each send is an
/// event of the Activity, where the last one comes from.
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

  factory AlertSend.fromJson(Map<String, dynamic> json) => AlertSend(
    sent: json['status'] == 'sent',
    message: json['message'] as String?,
    test: json['test'] as bool,
    durationMs: json['duration_ms'] as int,
    sentAt: DateTime.parse(json['sent_at'] as String),
  );

  Map<String, Object?> toJson() => {
    'status': sent ? 'sent' : 'failed',
    'message': message,
    'test': test,
    'duration_ms': durationMs,
    'sent_at': sentAt.toJsonDate(),
  };
}
