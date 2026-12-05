import 'package:service/dumpling.dart';

/// A webhook: a POST with a JSON to [url]. The URL is the secret (the ones
/// of Slack or Discord carry their token): only its host is kept in clear.
class WebhookSettings implements AlertSettings {
  static const String urlKey = 'url';
  static const int maxUrlLength = 2048;

  final String? url;

  @override
  final String? message;

  WebhookSettings({this.url, this.message});

  factory WebhookSettings.fromJson(Map<String, dynamic> json) =>
      WebhookSettings(
        url: json.field<String?>(urlKey),
        message: json.field<String?>('message'),
      );

  /// [url] as a URI when it is `http(s)://host…`, null otherwise.
  static Uri? parse(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
            const ['http', 'https'].contains(uri.scheme) &&
            uri.host.isNotEmpty
        ? uri
        : null;
  }

  @override
  ConstraintValidatorContext validate() => ConstraintValidatorContext()
    ..field(urlKey, url, sensitive: true)
        .size(min: 1, max: maxUrlLength)
        .custom(
          (value) => value == null || parse(value) != null
              ? null
              : intl.errors.validations.webhookUrl,
          code: 'validations.webhookUrl',
        )
    ..field('message', message).alertMessage();

  @override
  String? get subject => null;

  @override
  Map<String, Object?> stored(Map<String, String> secrets) => {
    'host': parse(secrets[urlKey]!)!.host,
    'message': message,
  };

  /// Nothing: the URL is the whole of where it goes, and it is the secret.
  @override
  Map<String, Object?> get target => const {};

  @override
  Map<String, String> get secrets => {urlKey: ?url?.trim()};

  @override
  List<String> get requiredSecrets => const [urlKey];
}
