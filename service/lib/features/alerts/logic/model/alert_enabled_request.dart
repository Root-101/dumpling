import 'package:service/dumpling.dart';

/// Body to turn an alert on or off.
class AlertEnabledRequest implements Validatable {
  final bool? enabled;

  AlertEnabledRequest({this.enabled});

  factory AlertEnabledRequest.fromJson(Map<String, dynamic> json) =>
      AlertEnabledRequest(enabled: json.field<bool?>('enabled'));

  @override
  ConstraintValidatorContext validate() =>
      ConstraintValidatorContext()..field('enabled', enabled).notNull();
}
