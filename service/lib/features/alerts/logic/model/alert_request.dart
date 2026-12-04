import 'package:service/dumpling.dart';

/// Body to create an alert, replace it or send a test. On a replace a
/// missing secret (the URL, a password) keeps the stored one. Whether it is
/// enabled is not here: [AlertEnabledRequest].
class AlertRequest implements Validatable {
  static const int maxNameLength = 64;

  final String? name;
  final String? type;

  /// Null when it is missing or [type] is unknown or disabled.
  final AlertSettings? settings;

  AlertRequest({this.name, this.type, this.settings});

  factory AlertRequest.fromJson(Map<String, dynamic> json) {
    final type = json.field<String?>('type');
    final settings = json.field<Map<String, dynamic>?>('settings');
    final alertType = AlertType.values.asNameMap()[type];
    return AlertRequest(
      name: json.field<String?>('name'),
      type: type,
      settings: settings == null || alertType == null
          ? null
          : AlertSettings.fromJson(alertType, settings),
    );
  }

  @override
  ConstraintValidatorContext validate() {
    final context = ConstraintValidatorContext()
      ..field('name', name?.trim()).notNull().size(min: 1, max: maxNameLength)
      ..field('type', type)
          .notNull()
          .isEnum(AlertType.values)
          .custom(
            (value) => alertType?.enabled ?? true
                ? null
                : intl.errors.validations.alertTypeDisabled,
            code: 'validations.alertTypeDisabled',
          );
    // The settings depend on the type: only checked for one that works
    if (alertType?.enabled ?? false) {
      context.field('settings', settings).notNull().valid();
    }
    return context;
  }

  AlertType? get alertType => AlertType.values.asNameMap()[type];

  String get trimmedName => name!.trim();
}
