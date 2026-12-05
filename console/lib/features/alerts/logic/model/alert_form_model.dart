import 'package:console/app_exporter.dart';

/// What the form of an alert holds. An empty secret keeps the saved one
class AlertFormModel {
  final String name;
  final String type;

  /// Webhook
  final String url;

  /// Email
  final String host;
  final int? port;
  final String security;
  final String username;
  final String password;
  final String from;

  /// The name beside [from]; the service puts *Dumpling* without one
  final String fromName;
  final List<String> to;
  final String subject;

  /// Both
  final String message;

  const AlertFormModel({
    required this.name,
    required this.type,
    this.url = '',
    this.host = '',
    this.port,
    this.security = EmailSecurity.starttls,
    this.username = '',
    this.password = '',
    this.from = '',
    this.fromName = '',
    this.to = const [],
    this.subject = '',
    this.message = '',
  });

  /// The body the service takes: what is empty is left out
  Map<String, dynamic> toRequest() {
    String? text(String value) => value.trim().isEmpty ? null : value.trim();
    return {
      'name': name,
      'type': type,
      'settings': type == AlertTypes.email
          ? {
              'host': host,
              'port': ?port,
              'security': security,
              'username': ?text(username),
              'password': ?(password.isEmpty ? null : password),
              'from': from,
              'from_name': ?text(fromName),
              'to': to,
              'subject': ?text(subject),
              'message': ?text(message),
            }
          : {'url': ?text(url), 'message': ?text(message)},
    };
  }
}
