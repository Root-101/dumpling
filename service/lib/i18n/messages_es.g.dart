///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

import 'messages.g.dart';

import 'package:intl/intl.dart';
import 'package:slang/generated.dart';

// Path: <root>
class ServiceMessagesEs
    with BaseTranslations<ServiceMessagesLocale, ServiceMessages>
    implements ServiceMessages {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [ServiceMessagesLocale.build] is preferred.
  ServiceMessagesEs({
    Map<String, Node>? overrides,
    PluralResolver? cardinalResolver,
    PluralResolver? ordinalResolver,
    TranslationMetadata<ServiceMessagesLocale, ServiceMessages>? meta,
  }) : assert(
         overrides == null,
         'Set "translation_overrides: true" in order to enable this feature.',
       ),
       _meta =
           meta ??
           TranslationMetadata(
             locale: ServiceMessagesLocale.es,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ) {
    _meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <es>.
  final TranslationMetadata<ServiceMessagesLocale, ServiceMessages> _meta;
  @override
  TranslationMetadata<ServiceMessagesLocale, ServiceMessages> get $meta =>
      _meta;

  /// Access flat map
  @override
  dynamic operator [](String key) => _meta.getTranslation(key);

  late final ServiceMessagesEs _root = this; // ignore: unused_field

  @override
  ServiceMessagesEs $copyWith({
    TranslationMetadata<ServiceMessagesLocale, ServiceMessages>? meta,
  }) => ServiceMessagesEs(meta: meta ?? this.$meta);

  // Translations
  @override
  late final ServiceMessages$errors$es errors = ServiceMessages$errors$es._(
    _root,
  );
  @override
  late final ServiceMessages$alerts$es alerts = ServiceMessages$alerts$es._(
    _root,
  );
}

// Path: errors
class ServiceMessages$errors$es implements ServiceMessages$errors$en {
  ServiceMessages$errors$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String get secretsUnreadable =>
      'Las credenciales guardadas no se descifran: este Dumpling corre con otra SECRETS_ENCRYPTION_KEY que la que se usó al guardarlas. Arráncalo con esa clave, o escríbelas de nuevo.';
  @override
  late final ServiceMessages$errors$auth$es auth =
      ServiceMessages$errors$auth$es._(_root);
  @override
  late final ServiceMessages$errors$workspaces$es workspaces =
      ServiceMessages$errors$workspaces$es._(_root);
  @override
  late final ServiceMessages$errors$sources$es sources =
      ServiceMessages$errors$sources$es._(_root);
  @override
  late final ServiceMessages$errors$destinations$es destinations =
      ServiceMessages$errors$destinations$es._(_root);
  @override
  late final ServiceMessages$errors$configs$es configs =
      ServiceMessages$errors$configs$es._(_root);
  @override
  late final ServiceMessages$errors$apiKeys$es apiKeys =
      ServiceMessages$errors$apiKeys$es._(_root);
  @override
  late final ServiceMessages$errors$alerts$es alerts =
      ServiceMessages$errors$alerts$es._(_root);
  @override
  late final ServiceMessages$errors$runs$es runs =
      ServiceMessages$errors$runs$es._(_root);
  @override
  late final ServiceMessages$errors$transfer$es transfer =
      ServiceMessages$errors$transfer$es._(_root);
  @override
  late final ServiceMessages$errors$validations$es validations =
      ServiceMessages$errors$validations$es._(_root);
}

// Path: alerts
class ServiceMessages$alerts$es implements ServiceMessages$alerts$en {
  ServiceMessages$alerts$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  late final ServiceMessages$alerts$test$es test =
      ServiceMessages$alerts$test$es._(_root);
}

// Path: errors.auth
class ServiceMessages$errors$auth$es implements ServiceMessages$errors$auth$en {
  ServiceMessages$errors$auth$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String get invalidCredentials => 'Usuario o contraseña incorrectos';
  @override
  String get tooManyLoginAttempts =>
      'Demasiados intentos de inicio de sesión fallidos';
}

// Path: errors.workspaces
class ServiceMessages$errors$workspaces$es
    implements ServiceMessages$errors$workspaces$en {
  ServiceMessages$errors$workspaces$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object slug}) =>
      'El workspace "${slug}" no existe.';
}

// Path: errors.sources
class ServiceMessages$errors$sources$es
    implements ServiceMessages$errors$sources$en {
  ServiceMessages$errors$sources$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object id}) =>
      'El origen "${id}" no existe en este workspace.';
  @override
  String inUse({required Object configs}) =>
      'Hay configs que respaldan este origen (${configs}): bórralas o conéctalas a otro origen primero.';
}

// Path: errors.destinations
class ServiceMessages$errors$destinations$es
    implements ServiceMessages$errors$destinations$en {
  ServiceMessages$errors$destinations$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object id}) =>
      'El destino "${id}" no existe en este workspace.';
  @override
  String inUse({required Object configs}) =>
      'Hay configs que escriben en este destino (${configs}): bórralas o conéctalas a otro destino primero.';
  @override
  String folderInUse({required Object config, required Object folder}) =>
      'La config "${config}" escribe en "${folder}": muévela antes de quitar esa carpeta.';
}

// Path: errors.configs
class ServiceMessages$errors$configs$es
    implements ServiceMessages$errors$configs$en {
  ServiceMessages$errors$configs$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object id}) =>
      'La config "${id}" no existe en este workspace.';
}

// Path: errors.apiKeys
class ServiceMessages$errors$apiKeys$es
    implements ServiceMessages$errors$apiKeys$en {
  ServiceMessages$errors$apiKeys$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object id}) =>
      'La API key "${id}" no existe en este workspace.';
}

// Path: errors.alerts
class ServiceMessages$errors$alerts$es
    implements ServiceMessages$errors$alerts$en {
  ServiceMessages$errors$alerts$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object id}) =>
      'La alerta "${id}" no existe en este workspace.';
}

// Path: errors.runs
class ServiceMessages$errors$runs$es implements ServiceMessages$errors$runs$en {
  ServiceMessages$errors$runs$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String notFound({required Object id}) =>
      'La ejecución "${id}" no existe en este workspace.';
  @override
  String get backupUnavailable =>
      'El backup de esta ejecución ya no se puede descargar.';
  @override
  String credentialsUnreadable({required Object name}) =>
      'Las credenciales del destino "${name}" no se descifran: este Dumpling corre con otra SECRETS_ENCRYPTION_KEY que la que se usó al guardarlas. Arráncalo con esa clave, o escribe de nuevo la clave secreta en el destino.';
  @override
  String get backupMissing =>
      'El backup ya no está en el destino: se eliminó o se movió fuera de Dumpling.';
  @override
  String get downloadExpired =>
      'Este enlace de descarga caducó o ya se usó: pide uno nuevo.';
  @override
  String backupUnreadable({required Object message}) =>
      'El destino no entregó el backup: ${message}';
}

// Path: errors.transfer
class ServiceMessages$errors$transfer$es
    implements ServiceMessages$errors$transfer$en {
  ServiceMessages$errors$transfer$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String get notAnExport => 'No es un fichero exportado por Dumpling';
  @override
  String version({required Object version}) =>
      'Este fichero es de un Dumpling más nuevo: este lee el formato de exportación hasta la versión ${version}. Actualiza Dumpling para importarlo';
  @override
  String get secrets =>
      'Las credenciales de este fichero no se descifran con esta SECRETS_ENCRYPTION_KEY: impórtalo en un Dumpling con la misma clave que el que lo exportó';
}

// Path: errors.validations
class ServiceMessages$errors$validations$es
    implements ServiceMessages$errors$validations$en {
  ServiceMessages$errors$validations$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String get cron =>
      'No es una expresión cron válida (minuto hora día mes día-de-la-semana)';
  @override
  String get objectKey => 'La clave del objeto no puede empezar por /';
  @override
  String get objectKeyExtension =>
      'Quita la extensión: se agrega según el formato del dump y la compresión';
  @override
  String get objectKeyDots =>
      'La clave del objeto no puede tener carpetas . o ..';
  @override
  String get sourceTypeDisabled =>
      'Este tipo de origen todavía no está disponible';
  @override
  String get destinationTypeDisabled =>
      'Este tipo de destino todavía no está disponible';
  @override
  String get s3Endpoint =>
      'No es una URL de endpoint (https://s3.us-east-1.amazonaws.com, http://minio:9000)';
  @override
  String get bucketName =>
      'No es un nombre de bucket válido: de 3 a 63 minúsculas, dígitos, puntos o guiones';
  @override
  String get folderPath => 'Usa minúsculas, dígitos, - . _ y / entre ellos';
  @override
  String get repeatedFolder => 'Cada carpeta solo puede aparecer una vez';
  @override
  String get unknownSource => 'No existe ese origen en este workspace';
  @override
  String get unknownDestination => 'No existe ese destino en este workspace';
  @override
  String get unknownFolder => 'Elige una de las carpetas del destino';
  @override
  String get folderOnRoot =>
      'Este destino no tiene carpetas: deja la carpeta vacía para escribir en la raíz';
  @override
  String get unknownNode =>
      'No es un nodo de este workspace: uno nuevo lleva un id que empieza por new_';
  @override
  String get repeatedNode => 'Cada nodo necesita su propio id';
  @override
  String get order => 'Lista cada id del workspace, una sola vez y nada más';
  @override
  String get permission =>
      'Usa solo permisos de un workspace: una API key no puede tener los demás';
  @override
  String get unknownConfig => 'No existe esa config en este workspace';
  @override
  String get limitWithout =>
      'Limitar a algunas configs necesita un permiso sobre configs o ejecuciones';
  @override
  String get notLimitable =>
      'Una API key limitada a algunas configs no puede crear configs, usar el canvas, ni cambiar o probar orígenes y destinos';
  @override
  String label({required Object max}) =>
      'Hasta ${max} letras, dígitos, . _ o -';
  @override
  String canvasPosition({required Object max}) =>
      'x e y deben estar entre -${max} y ${max}';
  @override
  String get postgresUrl =>
      'No es una URL de conexión de PostgreSQL (postgresql://usuario:contraseña@host:5432/base)';
  @override
  String get alertTypeDisabled =>
      'Este tipo de alerta todavía no está disponible';
  @override
  String get webhookUrl => 'No es una URL (https://host/ruta)';
  @override
  String get alertSubjectLines => 'El asunto es una sola línea';
  @override
  String alertPlaceholder({required Object name, required Object known}) =>
      'Placeholder desconocido "${name}": usa ${known}';
}

// Path: alerts.test
class ServiceMessages$alerts$test$es implements ServiceMessages$alerts$test$en {
  ServiceMessages$alerts$test$es._(this._root);

  final ServiceMessagesEs _root; // ignore: unused_field

  // Translations
  @override
  String get subject => 'Prueba de envío de alertas de Dumpling';
  @override
  String message({required Object workspace}) =>
      'Esta es una prueba de las alertas del workspace "${workspace}" en Dumpling. Si puedes leerla, funcionan.';
}

/// The flat map containing all translations for locale <es>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on ServiceMessagesEs {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
      'errors.secretsUnreadable' => 'Las credenciales guardadas no se descifran: este Dumpling corre con otra SECRETS_ENCRYPTION_KEY que la que se usó al guardarlas. Arráncalo con esa clave, o escríbelas de nuevo.',
      'errors.auth.invalidCredentials' => 'Usuario o contraseña incorrectos',
      'errors.auth.tooManyLoginAttempts' =>
        'Demasiados intentos de inicio de sesión fallidos',
      'errors.workspaces.notFound' => ({
        required Object slug,
      }) => 'El workspace "${slug}" no existe.',
      'errors.sources.notFound' => ({
        required Object id,
      }) => 'El origen "${id}" no existe en este workspace.',
      'errors.sources.inUse' => ({
        required Object configs,
      }) => 'Hay configs que respaldan este origen (${configs}): bórralas o conéctalas a otro origen primero.',
      'errors.destinations.notFound' => ({
        required Object id,
      }) => 'El destino "${id}" no existe en este workspace.',
      'errors.destinations.inUse' => ({
        required Object configs,
      }) => 'Hay configs que escriben en este destino (${configs}): bórralas o conéctalas a otro destino primero.',
      'errors.destinations.folderInUse' => ({
        required Object config,
        required Object folder,
      }) => 'La config "${config}" escribe en "${folder}": muévela antes de quitar esa carpeta.',
      'errors.configs.notFound' => ({
        required Object id,
      }) => 'La config "${id}" no existe en este workspace.',
      'errors.apiKeys.notFound' => ({
        required Object id,
      }) => 'La API key "${id}" no existe en este workspace.',
      'errors.alerts.notFound' => ({
        required Object id,
      }) => 'La alerta "${id}" no existe en este workspace.',
      'errors.runs.notFound' => ({
        required Object id,
      }) => 'La ejecución "${id}" no existe en este workspace.',
      'errors.runs.backupUnavailable' =>
        'El backup de esta ejecución ya no se puede descargar.',
      'errors.runs.credentialsUnreadable' => ({
        required Object name,
      }) => 'Las credenciales del destino "${name}" no se descifran: este Dumpling corre con otra SECRETS_ENCRYPTION_KEY que la que se usó al guardarlas. Arráncalo con esa clave, o escribe de nuevo la clave secreta en el destino.',
      'errors.runs.backupMissing' => 'El backup ya no está en el destino: se eliminó o se movió fuera de Dumpling.',
      'errors.runs.downloadExpired' =>
        'Este enlace de descarga caducó o ya se usó: pide uno nuevo.',
      'errors.runs.backupUnreadable' => ({
        required Object message,
      }) => 'El destino no entregó el backup: ${message}',
      'errors.transfer.notAnExport' =>
        'No es un fichero exportado por Dumpling',
      'errors.transfer.version' => ({
        required Object version,
      }) => 'Este fichero es de un Dumpling más nuevo: este lee el formato de exportación hasta la versión ${version}. Actualiza Dumpling para importarlo',
      'errors.transfer.secrets' => 'Las credenciales de este fichero no se descifran con esta SECRETS_ENCRYPTION_KEY: impórtalo en un Dumpling con la misma clave que el que lo exportó',
      'errors.validations.cron' => 'No es una expresión cron válida (minuto hora día mes día-de-la-semana)',
      'errors.validations.objectKey' =>
        'La clave del objeto no puede empezar por /',
      'errors.validations.objectKeyExtension' => 'Quita la extensión: se agrega según el formato del dump y la compresión',
      'errors.validations.objectKeyDots' =>
        'La clave del objeto no puede tener carpetas . o ..',
      'errors.validations.sourceTypeDisabled' =>
        'Este tipo de origen todavía no está disponible',
      'errors.validations.destinationTypeDisabled' =>
        'Este tipo de destino todavía no está disponible',
      'errors.validations.s3Endpoint' => 'No es una URL de endpoint (https://s3.us-east-1.amazonaws.com, http://minio:9000)',
      'errors.validations.bucketName' => 'No es un nombre de bucket válido: de 3 a 63 minúsculas, dígitos, puntos o guiones',
      'errors.validations.folderPath' =>
        'Usa minúsculas, dígitos, - . _ y / entre ellos',
      'errors.validations.repeatedFolder' =>
        'Cada carpeta solo puede aparecer una vez',
      'errors.validations.unknownSource' =>
        'No existe ese origen en este workspace',
      'errors.validations.unknownDestination' =>
        'No existe ese destino en este workspace',
      'errors.validations.unknownFolder' =>
        'Elige una de las carpetas del destino',
      'errors.validations.folderOnRoot' => 'Este destino no tiene carpetas: deja la carpeta vacía para escribir en la raíz',
      'errors.validations.unknownNode' => 'No es un nodo de este workspace: uno nuevo lleva un id que empieza por new_',
      'errors.validations.repeatedNode' => 'Cada nodo necesita su propio id',
      'errors.validations.order' =>
        'Lista cada id del workspace, una sola vez y nada más',
      'errors.validations.permission' => 'Usa solo permisos de un workspace: una API key no puede tener los demás',
      'errors.validations.unknownConfig' =>
        'No existe esa config en este workspace',
      'errors.validations.limitWithout' => 'Limitar a algunas configs necesita un permiso sobre configs o ejecuciones',
      'errors.validations.notLimitable' => 'Una API key limitada a algunas configs no puede crear configs, usar el canvas, ni cambiar o probar orígenes y destinos',
      'errors.validations.label' => ({
        required Object max,
      }) => 'Hasta ${max} letras, dígitos, . _ o -',
      'errors.validations.canvasPosition' => ({
        required Object max,
      }) => 'x e y deben estar entre -${max} y ${max}',
      'errors.validations.postgresUrl' => 'No es una URL de conexión de PostgreSQL (postgresql://usuario:contraseña@host:5432/base)',
      'errors.validations.alertTypeDisabled' =>
        'Este tipo de alerta todavía no está disponible',
      'errors.validations.webhookUrl' => 'No es una URL (https://host/ruta)',
      'errors.validations.alertSubjectLines' => 'El asunto es una sola línea',
      'errors.validations.alertPlaceholder' => ({
        required Object name,
        required Object known,
      }) => 'Placeholder desconocido "${name}": usa ${known}',
      'alerts.test.subject' => 'Prueba de envío de alertas de Dumpling',
      'alerts.test.message' => ({
        required Object workspace,
      }) => 'Esta es una prueba de las alertas del workspace "${workspace}" en Dumpling. Si puedes leerla, funcionan.',
      _ => null,
    };
  }
}
