import 'package:console/app_exporter.dart';

/// Who is told when a backup of the workspace fails, and how. Its secrets
/// (the URL of a webhook, a password) never come from the service
class AlertModel {
  final String id;
  final String name;
  final String type;

  /// What the service returns of its settings: no secrets
  final Map<String, dynamic> settings;
  final bool enabled;

  /// Null until it sends something after the service starts
  final AlertSendModel? lastSend;

  const AlertModel({
    required this.id,
    required this.name,
    required this.type,
    required this.settings,
    required this.enabled,
    this.lastSend,
  });

  bool get isEmail => type == AlertTypes.email;

  /// Of the webhook's URL, or the SMTP server
  String get host => settings['host'] as String? ?? '';

  List<String> get recipients =>
      (settings['to'] as List?)?.cast<String>() ?? const [];

  /// Where it goes, as the list shows it: the host of a webhook (never its
  /// URL), the first address of an email and how many more
  String get sendsTo {
    if (!isEmail) return host;
    final to = recipients;
    if (to.isEmpty) return '';
    return to.length == 1 ? to.first : '${to.first} +${to.length - 1}';
  }

  AlertModel copyWith({bool? enabled, AlertSendModel? lastSend}) => AlertModel(
    id: id,
    name: name,
    type: type,
    settings: settings,
    enabled: enabled ?? this.enabled,
    lastSend: lastSend ?? this.lastSend,
  );
}

/// How a test or the alert of a failed run went
class AlertSendModel {
  final bool sent;

  /// Why it failed, as the service says it (in English)
  final String? message;
  final DateTime sentAt;

  const AlertSendModel({
    required this.sent,
    required this.sentAt,
    this.message,
  });
}
