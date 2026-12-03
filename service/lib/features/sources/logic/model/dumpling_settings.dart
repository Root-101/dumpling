import 'package:service/dumpling.dart';

/// A Dumpling source has nothing to configure: it exports the workspace it is
/// in, which the engine tells its driver.
class DumplingSettings implements SourceSettings {
  @override
  ConstraintValidatorContext validate() => ConstraintValidatorContext();

  @override
  Map<String, Object?> toJson() => const {};

  @override
  Map<String, Object?> get target => const {};

  @override
  Map<String, String> get secrets => const {};

  @override
  List<String> get requiredSecrets => const [];
}
