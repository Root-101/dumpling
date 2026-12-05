import 'package:service/dumpling.dart';

/// How a kind of alert is sent. A new type (Telegram, ntfy…) is one more
/// implementation registered in [drivers], not a change elsewhere.
abstract class AlertDriver {
  /// The driver of each enabled type.
  static final Map<AlertType, AlertDriver> drivers = {
    AlertType.webhook: WebhookAlertDriver(),
    AlertType.email: EmailAlertDriver(),
  };

  /// Sends [content] with [settings] and its [secrets], from the service.
  /// An [AlertException] when it could not be sent.
  Future<void> send(
    AlertSettings settings,
    Map<String, String> secrets,
    AlertContent content,
  );
}

/// An alert could not be sent. Its [message] never has a secret (the URL of
/// a webhook, a password): it is logged and shown in the console.
class AlertException implements Exception {
  final String message;

  /// The network failed or the server asked to try again later (5xx, 429).
  final bool transient;

  AlertException(String message, {this.transient = false})
    : message = clipText(message);

  @override
  String toString() => message;
}
