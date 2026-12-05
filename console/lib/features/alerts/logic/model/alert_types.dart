/// The kinds of alert the console has a form for
abstract class AlertTypes {
  static const String webhook = 'webhook';
  static const String email = 'email';

  static const List<String> all = [webhook, email];
}

/// How an email alert talks to its SMTP server, and the usual port of each
abstract class EmailSecurity {
  static const String starttls = 'starttls';
  static const String tls = 'tls';
  static const String none = 'none';

  static const List<String> all = [starttls, tls, none];

  static int portOf(String security) => switch (security) {
    tls => 465,
    none => 25,
    _ => 587,
  };
}
