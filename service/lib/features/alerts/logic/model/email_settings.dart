import 'package:service/dumpling.dart';

/// `starttls` connects in clear and upgrades before anything is sent (the
/// usual, port 587); `tls` is encrypted from the start (465); `none` takes
/// what the server offers, so the password can travel in clear.
enum EmailSecurity {
  starttls(587),
  tls(465),
  none(25);

  final int defaultPort;

  const EmailSecurity(this.defaultPort);
}

/// An email through an SMTP server. The password is the secret.
class EmailSettings implements AlertSettings {
  static const String passwordKey = 'password';
  static const int maxRecipients = 20;
  static const String defaultFromName = 'Dumpling';

  final String? host;
  final int? port;

  /// [EmailSecurity]
  final String? security;
  final String? username;
  final String? password;
  final String? from;

  /// The name beside [from]; [defaultFromName] without one.
  final String? fromName;

  /// Null where the list had something that is not a text.
  final List<String?>? to;

  @override
  final String? subject;

  @override
  final String? message;

  EmailSettings({
    this.host,
    this.port,
    this.security,
    this.username,
    this.password,
    this.from,
    this.fromName,
    this.to,
    this.subject,
    this.message,
  });

  factory EmailSettings.fromJson(Map<String, dynamic> json) => EmailSettings(
    host: json.field<String?>('host'),
    port: json.field<int?>('port'),
    security: json.field<String?>('security'),
    username: json.field<String?>('username'),
    password: json.field<String?>(passwordKey),
    from: json.field<String?>('from'),
    fromName: json.field<String?>('from_name'),
    to: json
        .field<List<Object?>?>('to')
        ?.map((value) => value is String ? value.trim() : null)
        .toList(),
    subject: json.field<String?>('subject'),
    message: json.field<String?>('message'),
  );

  @override
  ConstraintValidatorContext validate() {
    final context = ConstraintValidatorContext()
      ..field('host', host?.trim()).notNull().size(min: 1, max: 255)
      ..field('port', port).min(1).max(65535)
      ..field('security', security).isEnum(EmailSecurity.values)
      ..field('username', username?.trim()).size(min: 1, max: 255)
      ..field(passwordKey, password, sensitive: true).size(min: 1, max: 1024)
      ..field('from', from?.trim()).notNull().email()
      ..field('from_name', senderName).size(min: 1, max: 100)
      ..field('to', to).notNull().size(min: 1, max: maxRecipients)
      ..field('subject', subject).alertSubject()
      ..field('message', message).alertMessage();
    for (final (i, address) in (to ?? const <String?>[]).indexed) {
      context.field('to[$i]', address).notNull().email();
    }
    return context;
  }

  EmailSecurity get mode => security == null
      ? EmailSecurity.starttls
      : EmailSecurity.values.byName(security!);

  int get portOrDefault => port ?? mode.defaultPort;

  String? get user => username?.trim();

  /// On one line: it goes in a header of the mail.
  String? get senderName => fromName?.replaceAll(RegExp(r'\s+'), ' ').trim();

  List<String> get recipients => [...?to?.nonNulls];

  @override
  Map<String, Object?> stored(Map<String, String> secrets) => {
    ...target,
    'from': from!.trim(),
    'from_name': senderName,
    'to': recipients,
    'subject': subject,
    'message': message,
  };

  /// The server and the user the password is sent to, and how.
  @override
  Map<String, Object?> get target => {
    'host': host!.trim(),
    'port': portOrDefault,
    'security': mode.name,
    'username': user,
  };

  @override
  Map<String, String> get secrets => {passwordKey: ?password};

  /// A server that asks for no sign-in has no password.
  @override
  List<String> get requiredSecrets =>
      user == null ? const [] : const [passwordKey];
}
