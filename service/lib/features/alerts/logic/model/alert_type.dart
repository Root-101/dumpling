/// How an alert is sent. Only the enabled ones can be created: one listed
/// but not enabled is shown by the console as coming soon.
enum AlertType {
  /// A POST with a JSON to a URL (Slack, Discord, ntfy, your own).
  webhook(enabled: true),

  /// Through an SMTP server.
  email(enabled: true);

  final bool enabled;

  const AlertType({this.enabled = false});

  Map<String, Object?> toJson() => {'type': name, 'enabled': enabled};
}
