import 'package:service/dumpling.dart';

/// Where an alert goes and what it says, one implementation per [AlertType].
/// The [secrets] (the URL of a webhook, a password) are write-only: they are
/// stored encrypted apart and never in [stored], which is what the API
/// returns and the database keeps.
abstract class AlertSettings implements Validatable {
  /// The settings of [type] in [json], or null for a type without them yet.
  static AlertSettings? fromJson(AlertType type, Map<String, dynamic> json) =>
      switch (type) {
        AlertType.webhook => WebhookSettings.fromJson(json),
        AlertType.email => EmailSettings.fromJson(json),
      };

  /// As saved under [type] ([stored]), to send with them.
  static AlertSettings saved(AlertType type, Map<String, dynamic> json) =>
      fromJson(type, json)!;

  /// What is kept and returned, once the [secrets] it is saved with are
  /// known (a webhook shows the host of its URL): never a secret.
  Map<String, Object?> stored(Map<String, String> secrets);

  /// The write-only values it carries, by name (`url`).
  Map<String, String> get secrets;

  /// The names of the write-only values an alert of this type needs.
  List<String> get requiredSecrets;

  /// Where its secrets go (a subset of [stored]): the stored ones are only
  /// reused while it stays the same.
  Map<String, Object?> get target;

  /// The template of the subject, for the types that have one; null: the
  /// default ([AlertContent.defaultSubject]).
  String? get subject;

  /// The template of the message; null: [AlertContent.defaultMessage].
  String? get message;
}

/// The rules of the texts an alert sends, shared by every type.
extension AlertTextRules on FieldValidator<String?> {
  /// A template of the message: optional, with something in it when given.
  FieldValidator<String?> alertMessage() =>
      size(min: 1, max: AlertContent.maxMessageLength)._placeholders();

  FieldValidator<String?> _placeholders() => custom((value) {
    final unknown = value == null ? null : AlertContent.unknownIn(value);
    return unknown == null
        ? null
        : intl.errors.validations.alertPlaceholder(
            name: unknown,
            known: AlertContent.placeholders.map((p) => '{$p}').join(', '),
          );
  }, code: 'validations.alertPlaceholder');

  /// A template of the subject: one line.
  FieldValidator<String?> alertSubject() =>
      size(min: 1, max: AlertContent.maxSubjectLength)
          .custom(
            (value) => value == null || !value.contains(RegExp(r'[\r\n]'))
                ? null
                : intl.errors.validations.alertSubjectLines,
            code: 'validations.alertSubjectLines',
          )
          ._placeholders();
}
