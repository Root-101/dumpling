///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

import 'package:intl/intl.dart';
import 'package:slang/generated.dart';

import 'strings.g.dart';

// Path: <root>
class AppTextsEs
    with BaseTranslations<AppLocale, AppTexts>
    implements AppTexts {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  AppTextsEs({
    Map<String, Node>? overrides,
    PluralResolver? cardinalResolver,
    PluralResolver? ordinalResolver,
    TranslationMetadata<AppLocale, AppTexts>? meta,
  }) : assert(
         overrides == null,
         'Set "translation_overrides: true" in order to enable this feature.',
       ),
       _meta =
           meta ??
           TranslationMetadata(
             locale: AppLocale.es,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ) {
    _meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <es>.
  final TranslationMetadata<AppLocale, AppTexts> _meta;
  @override
  TranslationMetadata<AppLocale, AppTexts> get $meta => _meta;

  /// Access flat map
  @override
  dynamic operator [](String key) => _meta.getTranslation(key);

  late final AppTextsEs _root = this; // ignore: unused_field

  @override
  AppTextsEs $copyWith({TranslationMetadata<AppLocale, AppTexts>? meta}) =>
      AppTextsEs(meta: meta ?? this.$meta);

  // Translations
  @override
  late final AppTexts$app$es app = AppTexts$app$es._(_root);
  @override
  late final AppTexts$common$es common = AppTexts$common$es._(_root);
  @override
  late final AppTexts$time$es time = AppTexts$time$es._(_root);
  @override
  late final AppTexts$errors$es errors = AppTexts$errors$es._(_root);
  @override
  late final AppTexts$nav$es nav = AppTexts$nav$es._(_root);
  @override
  late final AppTexts$auth$es auth = AppTexts$auth$es._(_root);
  @override
  late final AppTexts$colors$es colors = AppTexts$colors$es._(_root);
  @override
  late final AppTexts$workspaces$es workspaces = AppTexts$workspaces$es._(
    _root,
  );
  @override
  late final AppTexts$connections$es connections = AppTexts$connections$es._(
    _root,
  );
  @override
  late final AppTexts$sources$es sources = AppTexts$sources$es._(_root);
  @override
  late final AppTexts$destinations$es destinations = AppTexts$destinations$es._(
    _root,
  );
  @override
  late final AppTexts$canvas$es canvas = AppTexts$canvas$es._(_root);
  @override
  late final AppTexts$runs$es runs = AppTexts$runs$es._(_root);
  @override
  late final AppTexts$backups$es backups = AppTexts$backups$es._(_root);
  @override
  late final AppTexts$apiKeys$es apiKeys = AppTexts$apiKeys$es._(_root);
  @override
  late final AppTexts$alerts$es alerts = AppTexts$alerts$es._(_root);
  @override
  late final AppTexts$activity$es activity = AppTexts$activity$es._(_root);
}

// Path: app
class AppTexts$app$es implements AppTexts$app$en {
  AppTexts$app$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get name => 'Dumpling';
  @override
  String get needMoreSpace => 'Se necesita más espacio';
  @override
  String get initErrorTitle => 'La consola no pudo arrancar';
  @override
  String get initErrorHint =>
      'Comprueba que el servicio está en marcha y se puede alcanzar, y vuelve a intentarlo.';
  @override
  String get splashText => 'Conectando con el servicio de backups…';
  @override
  String version({required Object version}) => 'Dumpling v${version}';
}

// Path: common
class AppTexts$common$es implements AppTexts$common$en {
  AppTexts$common$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get longName =>
      'Los nombres largos se cortan en el canvas: uno más corto se lee mejor.';
  @override
  String get loading => 'Cargando';
  @override
  String get error => 'Error';
  @override
  String get tryAgain => 'Reintentar';
  @override
  String get cancel => 'Cancelar';
  @override
  String get close => 'Cerrar';
  @override
  String get required => 'Requerido';
  @override
  String get optional => '(opcional)';
  @override
  String get filters => 'Filtros';
  @override
  String get clearAll => 'Limpiar todo';
  @override
  String get done => 'Listo';
  @override
  String get copied => 'Copiado';
  @override
  String get all => 'Todos';
  @override
  String get selected => 'Elegido';
  @override
  String get soon => 'Pronto';
  @override
  String get edit => 'Editar';
  @override
  String get duplicate => 'Duplicar';
  @override
  String get delete => 'Eliminar';
  @override
  String get add => 'Agregar';
  @override
  String get clickToAdd => 'Clic para agregar';
  @override
  String get saving => 'Guardando…';
  @override
  String get saveChanges => 'Guardar cambios';
  @override
  String get noMatches => 'Nada coincide con tu búsqueda';
  @override
  String get clearSearch => 'Limpiar búsqueda y filtros';
  @override
  String get dragToReorder => 'Arrastra para ordenar';
  @override
  String get clearToReorder => 'Quita la búsqueda y los filtros para ordenar';
  @override
  String shownOf({required Object shown, required Object total}) =>
      '${shown} de ${total}';
  @override
  String optionsFor({required Object name}) => 'Opciones de ${name}';
  @override
  String get viewDetails => 'Ver detalle';
  @override
  String get refresh => 'Actualizar';
  @override
  String get listView => 'Lista';
  @override
  String get gridView => 'Cuadrícula';
  @override
  String get back => 'Atrás';
  @override
  String get next => 'Siguiente';
  @override
  String stepOf({required Object n, required Object total}) =>
      'Paso ${n} de ${total}';
  @override
  String backupCount({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} backup',
        other: '${n} backups',
      );
}

// Path: time
class AppTexts$time$es implements AppTexts$time$en {
  AppTexts$time$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String utc({required Object time}) => '${time} UTC';
  @override
  String local({required Object time}) => '${time} local';
}

// Path: errors
class AppTexts$errors$es implements AppTexts$errors$en {
  AppTexts$errors$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get requestCancelled => 'La petición al servidor fue cancelada';
  @override
  String get receiveTimeout =>
      'Tiempo de espera agotado al recibir datos del servidor';
  @override
  String get sendTimeout =>
      'Tiempo de espera agotado al enviar datos al servidor';
  @override
  String get badCertificate => 'Certificado inválido';
  @override
  String get validation => 'Error de validación';
  @override
  String get server => 'Error del servidor';
  @override
  String get unknown => 'Error desconocido';
  @override
  String get pageNotFound => 'Esta página no existe.';
  @override
  String get pageMissing => 'Esta página no existe';
  @override
  String get pageMissingHint =>
      'El backup, el origen o el workspace pueden haberse borrado, o el enlace está mal.';
  @override
  String get goToBackups => 'Ir a Backups';
  @override
  String get switchWorkspace => 'Cambiar de workspace';
  @override
  String get offlineTitle => 'Conexión perdida';
  @override
  String get offlineBanner => 'No hay conexión con el servidor de Dumpling.';
  @override
  String get offlineKept =>
      'Se muestra lo que se cargó antes; los backups siguen corriendo en el servidor.';
  @override
  String retryingIn({required int seconds}) => 'Reintentando en ${seconds} s…';
  @override
  String get retryNow => 'Reintentar ahora';
  @override
  String offline({required String url}) =>
      'No se puede conectar con el servicio de Dumpling en ${url}. Revisa que esté corriendo e inténtalo de nuevo.';
}

// Path: nav
class AppTexts$nav$es implements AppTexts$nav$en {
  AppTexts$nav$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String switchWorkspace({required Object name}) =>
      '${name} · cambiar de workspace';
  @override
  String get workspaces => 'Workspaces';
  @override
  String get backups => 'Backups';
  @override
  String get canvas => 'Editor del pipeline';
  @override
  String get sources => 'Orígenes';
  @override
  String get destinations => 'Destinos';
  @override
  String get runs => 'Registro de ejecuciones';
  @override
  String get apiKeys => 'API keys';
  @override
  String get alerts => 'Alertas';
  @override
  String get activity => 'Actividad';
  @override
  String failedRuns({required Object count}) => '${count} con fallos';
  @override
  String language({required Object name}) => 'Idioma: ${name}';
  @override
  String get expand => 'Expandir menú';
  @override
  String get collapse => 'Contraer menú';
  @override
  String get logout => 'Cerrar sesión';
}

// Path: auth
class AppTexts$auth$es implements AppTexts$auth$en {
  AppTexts$auth$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Inicia sesión';
  @override
  String get description => 'Gestiona los backups de tus bases de datos.';
  @override
  String get username => 'Usuario';
  @override
  String get usernameHint => 'Escribe tu usuario';
  @override
  String get password => 'Contraseña';
  @override
  String get passwordHint => 'Escribe tu contraseña';
  @override
  String get showPassword => 'Mostrar contraseña';
  @override
  String get hidePassword => 'Ocultar contraseña';
  @override
  String get button => 'Iniciar sesión';
  @override
  String get signingIn => 'Iniciando sesión…';
  @override
  String get failedHint => 'Revisa ambos e inténtalo de nuevo.';
  @override
  String retryIn({required num minutes}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        minutes,
        one: 'Vuelve a intentarlo en ${minutes} minuto.',
        other: 'Vuelve a intentarlo en ${minutes} minutos.',
      );
  @override
  String get envHint =>
      'El usuario y la contraseña se definen en el servidor con';
  @override
  String get envHintAnd => 'y';
  @override
  String get tagline => 'Backups';
  @override
  String get taglineAccent => 'sin esfuerzo';
  @override
  String get tagLightweight => 'Ligero';
  @override
  String get tagCanvas => 'Canvas drag & drop';
  @override
  String get tagWinter => 'Hecho con Winter';
  @override
  String get expiredTitle => 'Tu sesión expiró';
  @override
  String get expiredDescription =>
      'Tu sesión terminó tras 12 horas. Inicia sesión de nuevo para seguir donde lo dejaste.';
  @override
  String get toSignInPage => 'Ir a la página de inicio de sesión';
}

// Path: colors
class AppTexts$colors$es implements AppTexts$colors$en {
  AppTexts$colors$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get none => 'Sin color';
  @override
  String get custom => 'Color personalizado';
  @override
  String get apply => 'Aplicar';
  @override
  String get saturationBrightness => 'Saturación y brillo';
  @override
  String get hue => 'Tono';
  @override
  String contrast({required Object ratio}) =>
      'Inicial blanca sobre este color: ${ratio}:1';
  @override
  String contrastLow({required Object ratio}) =>
      'Poco contraste con la inicial blanca (${ratio}:1). Costará leerla.';
  @override
  String get hexInvalid =>
      'Escribe un color HEX de 6 dígitos, por ejemplo #0E7490';
  @override
  String get violet => 'Violeta';
  @override
  String get blue => 'Azul';
  @override
  String get teal => 'Verde azulado';
  @override
  String get green => 'Verde';
  @override
  String get amber => 'Ámbar';
  @override
  String get red => 'Rojo';
  @override
  String get pink => 'Rosa';
  @override
  String get slate => 'Pizarra';
}

// Path: workspaces
class AppTexts$workspaces$es implements AppTexts$workspaces$en {
  AppTexts$workspaces$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Workspaces';
  @override
  String get description =>
      'Cada workspace es independiente: su propio canvas, orígenes, destinos y backups.';
  @override
  String get create => 'Nuevo workspace';
  @override
  String get createHint =>
      'Un canvas nuevo para otro entorno, cliente o proyecto.';
  @override
  String get current => 'Actual';
  @override
  String copySlug({required String name}) =>
      'Copiar el slug de ${name}: el workspace en las URLs de la API';
  @override
  String get sources => 'Orígenes';
  @override
  String get destinations => 'Destinos';
  @override
  String get backups => 'Backups';
  @override
  String get noBackups => 'Todavía sin backups';
  @override
  String get healthy => 'Todo en orden';
  @override
  String failing({required Object count}) => '${count} con fallos';
  @override
  String get running => 'Ejecutándose ahora';
  @override
  String lastRun({required Object time}) => 'Última ejecución ${time}';
  @override
  String get noRuns => 'Todavía sin ejecuciones';
  @override
  String get openCanvas => 'Abrir canvas';
  @override
  String get switchAndOpen => 'Cambiar y abrir canvas';
  @override
  String get formTitle => 'Nuevo workspace';
  @override
  String get formDescription =>
      'Los workspaces no comparten nada: cada uno tiene su propio canvas, conexiones, backups e historial de ejecuciones.';
  @override
  String get name => 'Nombre';
  @override
  String get nameHint => 'p. ej. Staging';
  @override
  String get descriptionLabel => 'Descripción';
  @override
  String get descriptionHint => 'Para qué es este workspace';
  @override
  String get color => 'Color';
  @override
  String get emptyCanvas => 'Un workspace nuevo empieza con el canvas vacío.';
  @override
  String get createButton => 'Crear workspace';
  @override
  String get creating => 'Creando…';
  @override
  String created({required Object name}) => 'Workspace ${name} creado';
  @override
  String settingsOf({required Object name}) => 'Ajustes de ${name}';
  @override
  late final AppTexts$workspaces$transfer$es transfer =
      AppTexts$workspaces$transfer$es._(_root);
  @override
  late final AppTexts$workspaces$settings$es settings =
      AppTexts$workspaces$settings$es._(_root);
}

// Path: connections
class AppTexts$connections$es implements AppTexts$connections$en {
  AppTexts$connections$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get notTested => 'Sin probar';
  @override
  String get notTestedYet => 'Todavía sin probar';
  @override
  String get testing => 'Probando…';
  @override
  String get test => 'Probar conexión';
  @override
  String get testAgain => 'Probar de nuevo';
  @override
  String get testToContinue => 'Prueba la conexión para continuar';
  @override
  String get connected => 'Conectado';
  @override
  String get incompatible => 'Incompatible';
  @override
  String get incompatibleTitle =>
      'Conectó, pero el servidor es más nuevo que la herramienta de dump';
  @override
  String incompatibleSub({required Object server, required Object tool}) =>
      'Servidor ${server} · ${tool}. Actualiza la herramienta de dump donde corre Dumpling.';
  @override
  String get toolMissing => 'Falta la herramienta';
  @override
  String get toolMissingTitle =>
      'Conectó, pero la herramienta de dump no está instalada donde corre Dumpling';
  @override
  String get unreachable => 'Sin conexión';
  @override
  String get failedTitle => 'No se pudo conectar';
  @override
  String get lastCheck => 'Última prueba';
  @override
  String get checkTitle => 'Prueba de conexión';
  @override
  String get checkNote => 'Antes de cada ejecución y al probarla';
  @override
  String get checksTitle => 'Pruebas de conexión';
  @override
  String get checksRule =>
      'Cada prueba, y la de una ejecución cuando cambia el resultado';
  @override
  String get allInActivity => 'Todas en Actividad';
  @override
  String byTest({required Object name}) => 'Prueba · ${name}';
  @override
  String byRun({required Object name}) => 'Ejecución · ${name}';
  @override
  String get connection => 'Conexión';
  @override
  String get editConnection => 'Editar conexión';
}

// Path: sources
class AppTexts$sources$es implements AppTexts$sources$en {
  AppTexts$sources$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Orígenes';
  @override
  String get description =>
      'Lo que respalda este workspace: bases de datos PostgreSQL, y el propio workspace.';
  @override
  String get create => 'Nuevo origen';
  @override
  String get search => 'Buscar orígenes';
  @override
  String get columnName => 'Nombre';
  @override
  String get columnType => 'Tipo';
  @override
  String get columnHost => 'Host';
  @override
  String get columnBackups => 'Backups';
  @override
  String get columnStatus => 'Estado';
  @override
  String get emptyTitle => 'Todavía no hay orígenes';
  @override
  String get emptyDescription => 'Conecta una base de datos para respaldarla.';
  @override
  String inUse({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: 'Lo usa ${n} backup. Quítalo primero.',
        other: 'Lo usan ${n} backups. Quítalos primero.',
      );
  @override
  String deleteTitle({required Object name}) => '¿Eliminar el origen ${name}?';
  @override
  String get deleteConfirm =>
      'Ningún backup lo usa. Su conexión y su contraseña guardadas se borran de este workspace.';
  @override
  String deleted({required Object name}) => 'Origen ${name} eliminado';
  @override
  String get newTitle => 'Nuevo origen';
  @override
  String get editTitle => 'Editar origen';
  @override
  String get formDescription => 'Conecta lo que quieres respaldar.';
  @override
  String get stepType => 'Nombre y tipo';
  @override
  String get stepConnection => 'Conexión';
  @override
  String get stepOptions => 'Opciones y guardar';
  @override
  String get typeTitle => '¿Qué quieres respaldar?';
  @override
  String get connectionTitle => '¿Cómo se conecta Dumpling?';
  @override
  String get optionsTitle => 'Opciones y guardar';
  @override
  String get name => 'Nombre';
  @override
  String get nameHint => 'p. ej. orders-db';
  @override
  String get nameHelp =>
      'Cómo aparece en el canvas, en Backups y en el registro de ejecuciones.';
  @override
  String copyName({required Object name}) => '${name}-copia';
  @override
  String get connectWith => 'Conectar con';
  @override
  String get byFields => 'Campos';
  @override
  String get byUrl => 'URL de conexión';
  @override
  String get host => 'Host';
  @override
  String get port => 'Puerto';
  @override
  String get portInvalid => 'De 1 a 65535';
  @override
  String get database => 'Base de datos';
  @override
  String get username => 'Usuario';
  @override
  String get password => 'Contraseña';
  @override
  String get passwordKeepHint =>
      'Vacía mantiene la guardada (mismo servidor y usuario)';
  @override
  String get passwordHelp =>
      'Usa un rol de solo lectura. Se guarda cifrada y no se vuelve a mostrar.';
  @override
  String get connectionUrl => 'URL de conexión';
  @override
  String get urlHelp =>
      'La contraseña de la URL se guarda cifrada y no se vuelve a mostrar.';
  @override
  String get urlHelpEditing =>
      'Si la URL no trae contraseña, se mantiene la guardada mientras no cambien el host, la base y el usuario.';
  @override
  String get urlInvalid =>
      'Usa el formato postgresql://usuario:contraseña@host:5432/base';
  @override
  String get dumpFormat => 'Formato del dump';
  @override
  String get formatCustom => 'Custom (pg_dump -Fc)';
  @override
  String get formatPlain => 'SQL plano';
  @override
  String get sslMode => 'TLS';
  @override
  String get sslRequire => 'Obligatorio';
  @override
  String get sslDisable => 'Desactivado';
  @override
  String get sslRequireHelp =>
      'La conexión va cifrada (sin comprobar el certificado) y la contraseña nunca viaja en claro.';
  @override
  String get sslDisableWarning =>
      'Sin TLS la contraseña y los datos viajan en claro: solo para una base de datos en una red de confianza.';
  @override
  String get testIdle =>
      'Revisa el usuario, el acceso a la base de datos y el TLS de arriba.';
  @override
  String get testedTlsOn => '✓ Probada · TLS activo';
  @override
  String get testedTlsOff => '✓ Probada · sin TLS';
  @override
  String connectedAs({required Object user}) => 'Conectado como ${user}';
  @override
  String get createButton => 'Crear origen';
  @override
  String created({required Object name}) => 'Origen ${name} creado';
  @override
  String saved({required Object name}) => 'Origen ${name} guardado';
  @override
  String detailDescription({required Object type}) =>
      'Una base de datos ${type} que este workspace respalda.';
  @override
  String get statBackups => 'Backups';
  @override
  String statDestinations({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        zero: 'ninguno aún',
        one: 'en ${n} destino',
        other: 'en ${n} destinos',
      );
  @override
  String get statLastBackup => 'Último backup';
  @override
  String get sectionUses => 'Backups de este origen';
  @override
  String get openEditor => 'Abrir editor';
  @override
  String get noUses =>
      'Ningún backup lo usa todavía. Conéctalo a un destino en el editor de pipelines.';
  @override
  String get columnBackup => 'Backup';
  @override
  String get columnSchedule => 'Horario';
  @override
  String get columnLastRun => 'Última ejecución';
  @override
  String get columnNextRun => 'Siguiente';
  @override
  String get cronUtc => 'cron · UTC';
  @override
  String get paused => 'En pausa';
  @override
  String get neverRun => 'Aún no se ejecuta';
  @override
  String get passwordStored => '•••••••• · guardada cifrada';
  @override
  String get dumplingTool => 'este workspace';
  @override
  String get thisDumpling => 'Este Dumpling';
  @override
  String get dumplingConnectionTitle => 'Nada que conectar';
  @override
  String get dumplingConnectionHelp =>
      'Este origen es el propio workspace: su backup es el mismo archivo que Exportar (el canvas, las credenciales cifradas tal como se guardan y las ejecuciones del último mes), escrito en un destino según su horario como cualquier otro backup.';
  @override
  String get dumplingTestIdle =>
      'No hay servidor al que llegar: siempre conecta.';
  @override
  String get dumplingOptionsHelp =>
      'Nada que elegir: el archivo es un .json que Importar, en Workspaces, restaura con la misma SECRETS_ENCRYPTION_KEY. Quien pueda leer el bucket lee sus hosts, usuarios y registros de ejecución; las contraseñas siguen cifradas.';
  @override
  String get tested => '✓ Probada';
  @override
  String get dumplingDescription =>
      'La exportación de este workspace, respaldada como una base de datos.';
}

// Path: destinations
class AppTexts$destinations$es implements AppTexts$destinations$en {
  AppTexts$destinations$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Destinos';
  @override
  String get description =>
      'Donde este workspace escribe los backups: buckets S3.';
  @override
  String get create => 'Nuevo destino';
  @override
  String get search => 'Buscar destinos';
  @override
  String get columnName => 'Nombre';
  @override
  String get columnType => 'Tipo';
  @override
  String get columnEndpoint => 'Endpoint';
  @override
  String get columnBackups => 'Backups';
  @override
  String get columnStatus => 'Estado';
  @override
  String get bucketRoot => 'Raíz del bucket';
  @override
  String folderCount({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} carpeta',
        other: '${n} carpetas',
      );
  @override
  String showFolders({required Object name}) =>
      'Mostrar las carpetas de ${name}';
  @override
  String hideFolders({required Object name}) =>
      'Ocultar las carpetas de ${name}';
  @override
  String get emptyTitle => 'Todavía no hay destinos';
  @override
  String get emptyDescription => 'Agrega un bucket donde escribir los backups.';
  @override
  String inUse({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: 'Lo usa ${n} backup. Quítalo primero.',
        other: 'Lo usan ${n} backups. Quítalos primero.',
      );
  @override
  String deleteTitle({required Object name}) => '¿Eliminar el destino ${name}?';
  @override
  String get deleteConfirm =>
      'Ningún backup lo usa. Su conexión y sus llaves guardadas se borran de este workspace. Los archivos que ya están en el bucket se quedan ahí.';
  @override
  String deleted({required Object name}) => 'Destino ${name} eliminado';
  @override
  String get noFolders =>
      'Sin carpetas · la raíz del bucket es el único punto de conexión';
  @override
  String folderUsed({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} backup',
        other: '${n} backups',
      );
  @override
  String get notUsedYet => 'Sin usar';
  @override
  String deleteFolder({required Object path}) => 'Eliminar la carpeta ${path}';
  @override
  String get folderLocked => 'La usan backups. Reconéctalos primero.';
  @override
  String get addFolder => 'Agregar carpeta';
  @override
  String get folderHint => '/nombre-carpeta';
  @override
  String get folderEmpty => 'Escribe el nombre de la carpeta';
  @override
  String get folderInvalid => 'Minúsculas, dígitos, - . _ y / entre ellos';
  @override
  String get folderRepeated => 'Esa carpeta ya existe';
  @override
  String folderAdded({required Object path}) => 'Carpeta ${path} agregada';
  @override
  String folderDeleted({required Object path}) => 'Carpeta ${path} eliminada';
  @override
  String get newTitle => 'Nuevo destino';
  @override
  String get editTitle => 'Editar destino';
  @override
  String get formDescription => 'Elige dónde se escriben los backups.';
  @override
  String get stepType => 'Nombre y tipo';
  @override
  String get stepConnection => 'Conexión';
  @override
  String get stepFolders => 'Carpetas';
  @override
  String get typeTitle => '¿A dónde van los backups?';
  @override
  String get connectionTitle => '¿Cómo se conecta Dumpling?';
  @override
  String get foldersTitle => 'Carpetas';
  @override
  String get name => 'Nombre';
  @override
  String get nameHint => 'p. ej. bucket-backups';
  @override
  String get nameHelp => 'Cómo aparece en el canvas y en Backups.';
  @override
  String copyName({required Object name}) => '${name}-copia';
  @override
  String get endpoint => 'Endpoint';
  @override
  String get endpointHelp =>
      'Cualquier URL compatible con S3. Para AWS usa https://s3.<región>.amazonaws.com.';
  @override
  String get bucket => 'Bucket';
  @override
  String get region => 'Región';
  @override
  String get accessKeyId => 'Access key ID';
  @override
  String get secretKey => 'Secret key';
  @override
  String get secretKeepHint =>
      'Vacía mantiene la guardada (mismo endpoint y bucket)';
  @override
  String get secretHelp => 'Se guarda cifrada y no se vuelve a mostrar.';
  @override
  String get pathStyle => 'Direcciones path-style';
  @override
  String get pathStyleHelp =>
      'La necesitan casi todos los servidores S3 propios.';
  @override
  String get permissions =>
      'Permisos: s3:PutObject y s3:AbortMultipartUpload para los backups, s3:DeleteObject para la retención y s3:GetObject para descargar un backup.';
  @override
  late final AppTexts$destinations$perms$es perms =
      AppTexts$destinations$perms$es._(_root);
  @override
  String get foldersHelp =>
      'Opcionales. Cada carpeta es un punto de conexión del canvas; con carpetas, la raíz del bucket no lo es. Cada carpeta nueva se prueba antes de guardar.';
  @override
  String get testIdle =>
      'Dumpling inicia y cancela una subida multipart en la raíz del bucket; no queda nada en el bucket.';
  @override
  String foldersPending({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} carpeta sin probar todavía.',
        other: '${n} carpetas sin probar todavía.',
      );
  @override
  String get foldersAllChecked => 'Se puede escribir en todas las carpetas.';
  @override
  String get foldersRootCheckedShort =>
      'La raíz del bucket se probó en el paso 2.';
  @override
  String get folderWritable => 'Con escritura';
  @override
  String get folderNotChecked => 'Sin probar';
  @override
  String get foldersRootChecked =>
      'Sin carpetas: los backups van a la raíz del bucket, ya probada en el paso 2.';
  @override
  String checkFolders({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: 'Probar ${n} carpeta',
        other: 'Probar ${n} carpetas',
      );
  @override
  String get checkAgain => 'Probar de nuevo';
  @override
  String get checkingFolders => 'Probando…';
  @override
  String get checkFoldersToSave => 'Prueba las carpetas nuevas para guardar';
  @override
  String connectedSub({required Object bucket}) =>
      '${bucket} · no quedó nada en el bucket';
  @override
  String get rootWritable => '✓ Raíz con escritura';
  @override
  String get createButton => 'Crear destino';
  @override
  String created({required Object name}) => 'Destino ${name} creado';
  @override
  String saved({required Object name}) => 'Destino ${name} guardado';
  @override
  String get detailDescription =>
      'Un bucket donde este workspace escribe backups.';
  @override
  String get statBackups => 'Backups';
  @override
  String get statBackupsSub => 'escriben aquí';
  @override
  String get statFolders => 'Carpetas';
  @override
  String get statFoldersSub => 'puntos de conexión';
  @override
  String get sectionFolders => 'Carpetas';
  @override
  String get columnFolder => 'Carpeta';
  @override
  String get columnWrittenBy => 'Lo escribe';
  @override
  String get accessKey => 'Access key';
  @override
  String get on => 'Sí';
  @override
  String get off => 'No';
  @override
  late final AppTexts$destinations$typeSub$es typeSub =
      AppTexts$destinations$typeSub$es._(_root);
}

// Path: canvas
class AppTexts$canvas$es implements AppTexts$canvas$en {
  AppTexts$canvas$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get description =>
      'Conecta orígenes con destinos para armar los backups de este workspace.';
  @override
  String get save => 'Guardar canvas';
  @override
  String get saved => 'Canvas guardado';
  @override
  String get unsavedTitle => '¿Descartar los cambios?';
  @override
  String get unsavedDescription =>
      'El canvas tiene cambios sin guardar. Si sales, se descartan.';
  @override
  String get discard => 'Descartar';
  @override
  String get newConfig => 'Nueva config';
  @override
  String get removeFromCanvas => 'Quitar del canvas';
  @override
  String get allSourcesPlaced => 'Todos los orígenes están en el canvas';
  @override
  String get allDestinationsPlaced => 'Todos los destinos están en el canvas';
  @override
  String get workspaceDefault => 'Predeterminado del workspace';
  @override
  String get neverRun => 'Nunca se ha ejecutado';
  @override
  String get disabled => 'Desactivada';
  @override
  String orphans({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} config incompleta',
        other: '${n} configs incompletas',
      );
  @override
  String get orphansHelp =>
      'Solo se guardan los flujos completos (origen → config → destino). Las configs en ámbar se descartan al guardar; los orígenes y destinos se quedan.';
  @override
  String get semantics =>
      'Canvas. Mantén Espacio y arrastra para moverlo; clic derecho para opciones; las flechas lo mueven; Ctrl y la rueda hacen zoom; F lo centra; haz clic en una conexión y pulsa Supr para quitarla; Escape cierra la config';
  @override
  String get addSource => 'Origen';
  @override
  String get addDestination => 'Destino';
  @override
  String get deleteConfig => 'Eliminar config';
  @override
  String get editConfig => 'Editar config';
  @override
  String get removeConnection => 'Quitar conexión';
  @override
  String get removeConnectionKey => 'Quitar conexión (Supr)';
  @override
  String get configHere => 'La config se crea aquí';
  @override
  String get releaseToCreate => 'Suelta para crear la config';
  @override
  String get dragToDestination => 'Arrastra hasta un destino';
  @override
  String get last => 'Última';
  @override
  String get next => 'Próxima';
  @override
  late final AppTexts$canvas$runStatus$es runStatus =
      AppTexts$canvas$runStatus$es._(_root);
  @override
  late final AppTexts$canvas$frequency$es frequency =
      AppTexts$canvas$frequency$es._(_root);
  @override
  String get addFolder => '+ Agregar carpeta';
  @override
  String addFolderTitle({required String name}) =>
      'Agregar una carpeta a ${name}';
  @override
  String get addFolderDescription =>
      'Cada carpeta es un punto de conexión. Se crea en el bucket al guardar el canvas.';
  @override
  String get addFolderRoot =>
      'Con la primera carpeta, la raíz del bucket deja de ser un punto de conexión: las configs que escriben ahí se desconectan.';
  @override
  late final AppTexts$canvas$keys$es keys = AppTexts$canvas$keys$es._(_root);
  @override
  late final AppTexts$canvas$shortcuts$es shortcuts =
      AppTexts$canvas$shortcuts$es._(_root);
  @override
  late final AppTexts$canvas$view$es view = AppTexts$canvas$view$es._(_root);
  @override
  late final AppTexts$canvas$inspector$es inspector =
      AppTexts$canvas$inspector$es._(_root);
  @override
  late final AppTexts$canvas$columns$es columns = AppTexts$canvas$columns$es._(
    _root,
  );
  @override
  String get folder => 'Carpeta';
  @override
  late final AppTexts$canvas$testRun$es testRun = AppTexts$canvas$testRun$es._(
    _root,
  );
  @override
  late final AppTexts$canvas$run$es run = AppTexts$canvas$run$es._(_root);
  @override
  late final AppTexts$canvas$guide$es guide = AppTexts$canvas$guide$es._(_root);
}

// Path: runs
class AppTexts$runs$es implements AppTexts$runs$en {
  AppTexts$runs$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Registro de ejecuciones';
  @override
  String get download => 'Descargar';
  @override
  String get deleted => 'Eliminado';
  @override
  String deletedOn({required Object time}) =>
      'Eliminado por la retención el ${time}';
  @override
  String get replaced =>
      'Reemplazado por un backup posterior con la misma clave del objeto';
  @override
  String get missing =>
      'Ya no está en el destino: se eliminó o se movió fuera de Dumpling';
  @override
  String get oldBackup =>
      'Hecho antes de que los backups se pudieran descargar';
  @override
  String readDenied({required Object name}) =>
      '${name} no puede leer objetos: s3:GetObject denegado';
  @override
  String get destinationChanged =>
      'Su destino se eliminó o ahora apunta a otro bucket';
  @override
  String get description =>
      'Cada ejecución de backup de este workspace: programada, manual o por la API. Horas en UTC, tu hora local debajo.';
  @override
  String get search => 'Buscar por backup, origen o destino';
  @override
  String get columnStatus => 'Estado';
  @override
  String get columnStarted => 'Inicio';
  @override
  String get columnDuration => 'Duración';
  @override
  String get columnSize => 'Tamaño';
  @override
  String get scheduled => 'Programada';
  @override
  String get manual => 'Manual';
  @override
  String get api => 'API';
  @override
  String get emptyTitle => 'Aún no hay ejecuciones';
  @override
  String get emptyDescription =>
      'Los backups se ejecutan según su programación, o con Ejecutar ahora en el editor.';
  @override
  String get newestOnly =>
      'Solo se muestran las 200 ejecuciones más recientes.';
  @override
  String get log => 'Log (UTC)';
  @override
  String get copyLog => 'Copiar log';
  @override
  String get logCopied => 'Log copiado';
  @override
  String get copyRunId => 'Copiar el id de esta ejecución';
  @override
  String get retryNow => 'Reintentar ahora';
  @override
  String get runAgain => 'Ejecutar de nuevo';
  @override
  String runStarted({required String name}) =>
      '${name} empezó: síguela en el registro de ejecuciones';
  @override
  String get logLive =>
      'El log aparece aquí a medida que la ejecución lo escribe.';
  @override
  String get noLog => 'Esta ejecución no tiene log.';
  @override
  String today({required String date}) => 'Hoy · ${date} (UTC)';
  @override
  String yesterday({required String date}) => 'Ayer · ${date} (UTC)';
  @override
  String day({required String date}) => '${date} (UTC)';
  @override
  String succeeded({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} correcta',
        other: '${n} correctas',
      );
  @override
  String failedCount({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} fallida',
        other: '${n} fallidas',
      );
  @override
  String savedIn({required String size, required String duration}) =>
      '${size} en ${duration}';
  @override
  String get inProgress => 'En curso';
  @override
  String soFar({required String size}) => 'En curso · ${size} hasta ahora';
  @override
  String soFarOf({required Object percent, required Object size}) =>
      'En curso · ~${percent} % · ${size} hasta ahora';
  @override
  String get columnStartedBy => 'Iniciada por';
  @override
  String get sourceType => 'Tipo de origen';
  @override
  String get destinationType => 'Tipo de destino';
  @override
  String get queued => 'En cola: empieza cuando termine la ejecución en curso';
  @override
  String get labelTooltip => 'Etiqueta enviada con la ejecución';
  @override
  String get viewRun => 'Ver ejecución';
  @override
  String get steps => 'Pasos';
  @override
  String stepConnect({required String name}) => 'Conectar con ${name}';
  @override
  String stepDump({required String name}) => 'Volcar y subir a ${name}';
  @override
  String get stepSkipped => 'Omitido';
  @override
  String get stepWaiting => 'En espera';
  @override
  String get resultSuccess => 'Backup guardado';
  @override
  String get resultFailed => 'El backup falló';
  @override
  String get resultRunning => 'En curso. Se actualiza solo.';
  @override
  String get resultQueued =>
      'Empieza cuando termine la ejecución en curso de esta config.';
}

// Path: backups
class AppTexts$backups$es implements AppTexts$backups$en {
  AppTexts$backups$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Backups';
  @override
  String get description =>
      'Cada backup de este workspace, su última ejecución y la siguiente.';
  @override
  String get openEditor => 'Abrir editor';
  @override
  String get newBackup => 'Nuevo backup';
  @override
  String get healthy => 'Correctos';
  @override
  String get healthySub => 'la última ejecución salió bien';
  @override
  String get failing => 'Con fallas';
  @override
  String get failingSub => 'requieren atención';
  @override
  String get paused => 'Pausado';
  @override
  String get nextBackupIn => 'Próximo backup en';
  @override
  String get nothingScheduled => 'Nada programado';
  @override
  String updatingIn({required Object seconds}) => 'Actualizando en ${seconds}…';
  @override
  String get updating => 'Actualizando…';
  @override
  String get search => 'Buscar backups';
  @override
  String get columnStatus => 'Estado';
  @override
  String get columnConfig => 'Config';
  @override
  String get columnSource => 'Origen';
  @override
  String get columnDestination => 'Destino';
  @override
  String get columnSchedule => 'Programación';
  @override
  String get everyHour => 'Cada hora';
  @override
  String everyHourAt({required String minute}) => 'Cada hora a los :${minute}';
  @override
  String dailyAt({required String time}) => 'Diario a las ${time}';
  @override
  String sundaysAt({required String time}) => 'Los domingos a las ${time}';
  @override
  String everyHours({required int n}) => 'Cada ${n} horas';
  @override
  String get columnLastRun => 'Último backup';
  @override
  String get columnNextRun => 'Próximo backup';
  @override
  String get allSources => 'Todos los orígenes';
  @override
  String get allDestinations => 'Todos los destinos';
  @override
  String shown({required Object shown, required Object total}) =>
      '${shown} de ${total} backups';
  @override
  String showing({required Object shown, required Object total}) =>
      'Mostrando ${shown} de ${total} backups';
  @override
  String timesNote({required Object utc, required Object local}) =>
      'Horas en UTC · ahora ${utc} (${local})';
  @override
  String get sort => 'Orden:';
  @override
  String get sortBy => 'Ordenar por';
  @override
  String get sortLast => 'Último backup';
  @override
  String get sortLastSub => 'El más reciente primero';
  @override
  String get sortLastOld => 'Último backup';
  @override
  String get sortLastOldSub => 'El más antiguo primero';
  @override
  String get sortNext => 'Próximo backup';
  @override
  String get sortNextSub => 'El más cercano primero';
  @override
  String get sortName => 'Nombre del origen';
  @override
  String get sortNameSub => 'De la A a la Z';
  @override
  String get sortManual => 'Manual';
  @override
  String get sortManualSub => 'Arrastra las filas para ordenarlas';
  @override
  String inTime({required Object time}) => 'en ${time}';
  @override
  String startedAgo({required Object time}) => 'Empezó hace ${time}';
  @override
  String startedAgoOf({required Object time, required Object percent}) =>
      'Empezó hace ${time} · ~${percent} %';
  @override
  String runNowFor({required Object name}) => 'Ejecutar ${name} ahora';
  @override
  String get showRuns => 'Ver las ejecuciones';
  @override
  String get hideRuns => 'Ocultar las ejecuciones';
  @override
  String moreFor({required Object name}) => 'Más acciones de ${name}';
  @override
  String get viewLastRun => 'Ver la última ejecución';
  @override
  String get editConfig => 'Editar config';
  @override
  String get deleteBackup => 'Eliminar backup';
  @override
  String get recentRuns => 'Ejecuciones recientes';
  @override
  String get copyConfigId => 'Copiar id de la config';
  @override
  String get noRuns => 'Aún no hay ejecuciones';
  @override
  String get viewLog => 'Ver log';
  @override
  String get viewDetails => 'Ver detalle';
  @override
  String get noFile => 'No se escribió archivo';
  @override
  String get uploading => 'Subiendo…';
  @override
  String get manual => 'Manual';
  @override
  String get scheduled => 'Programada';
  @override
  String deleteTitle({required Object name}) => '¿Eliminar el backup ${name}?';
  @override
  String get deleteConfirm =>
      'Su programación se detiene. Sus ejecuciones quedan en el registro y los archivos que ya están en el destino se quedan ahí.';
  @override
  String deleted({required Object name}) => 'Backup ${name} eliminado';
  @override
  String saved({required Object name}) => 'Backup ${name} guardado';
  @override
  String get emptyDescription =>
      'Conecta un origen con un destino en el editor para crear uno.';
}

// Path: apiKeys
class AppTexts$apiKeys$es implements AppTexts$apiKeys$en {
  AppTexts$apiKeys$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'API keys';
  @override
  String get description =>
      'Keys para que otros sistemas usen este workspace por la API: un pipeline de despliegue, un script, una integración.';
  @override
  String get howTo => 'Cómo usar una key';
  @override
  String get create => 'Nueva API key';
  @override
  String get search => 'Buscar keys por nombre o id';
  @override
  String get columnName => 'Nombre';
  @override
  String get columnAccess => 'Acceso';
  @override
  String get columnConfigs => 'Configs';
  @override
  String get columnCreated => 'Creada';
  @override
  String get columnLastUsed => 'Último uso';
  @override
  String permissionCount({required Object n}) => '${n} permisos';
  @override
  String get allConfigs => 'Todas las configs';
  @override
  String configCount({required Object n}) => '${n} configs';
  @override
  String get everyConfig =>
      'Todas las configs del workspace, también las nuevas';
  @override
  String get neverUsed => 'Sin usar';
  @override
  String ran({required Object config}) => 'ejecutó ${config}';
  @override
  String get footer =>
      'Una key se muestra una sola vez, al crearla. No vencen: para renovar una, crea otra y borra la vieja. No forman parte de una exportación.';
  @override
  String get emptyTitle => 'Aún no hay API keys';
  @override
  String get emptyDescription =>
      'Una key deja que un pipeline u otro sistema use este workspace sin tu contraseña: ejecutar un backup antes de un despliegue y esperarlo, leer el registro de ejecuciones, agregar orígenes. Cada key hace solo lo que permitas.';
  @override
  String get run => 'Ejecutar backups';
  @override
  String get runSub => 'Lanza backups y sigue sus ejecuciones';
  @override
  String get read => 'Solo lectura';
  @override
  String get readSub => 'Ve todo, no cambia nada';
  @override
  String get full => 'Acceso completo';
  @override
  String get fullSub => 'Todo en este workspace';
  @override
  String get custom => 'Personalizada';
  @override
  String get filterAccess => 'Acceso';
  @override
  String get filterConfig => 'Config';
  @override
  String get filterPermission => 'Permiso';
  @override
  String get unlimited => 'Todas las configs';
  @override
  String get newTitle => 'Nueva API key';
  @override
  String editTitle({required Object name}) => 'Editar ${name}';
  @override
  String get name => 'Nombre';
  @override
  String get nameHint =>
      'Qué la usa. El registro de ejecuciones lo muestra en las ejecuciones que lanza.';
  @override
  String get access => 'Acceso';
  @override
  String permissions({required Object n, required Object total}) =>
      'Permisos · ${n} de ${total}';
  @override
  String get limit => 'Solo algunas configs';
  @override
  String get limitHint =>
      'Ejecuta solo estas y ve solo sus ejecuciones, y no puede crear configs, usar el canvas ni cambiar orígenes o destinos. Apagado: todas las configs del workspace, también las nuevas.';
  @override
  String get limitOff =>
      'Solo para configs y ejecuciones: dale a la key un permiso sobre ellas para limitarla.';
  @override
  String get notLimitable =>
      'No con Solo algunas configs: llega más allá de ellas';
  @override
  String get noConfigs => 'Este workspace aún no tiene configs.';
  @override
  String get renewNote =>
      'La key no cambia. Para renovarla, crea otra y borra esta.';
  @override
  String summaryAll({required Object n}) => 'Todas las configs · ${n} permisos';
  @override
  String summarySome({required num configs, required Object n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        configs,
        one: '${configs} config · ${n} permisos',
        other: '${configs} configs · ${n} permisos',
      );
  @override
  String get save => 'Guardar';
  @override
  String get createButton => 'Crear key';
  @override
  String readyTitle({required Object name}) => '${name} está lista';
  @override
  String get readyWarning =>
      'Cópiala ahora: no se vuelve a mostrar. Si la pierdes, bórrala y crea otra.';
  @override
  String get copy => 'Copiar';
  @override
  String get copied => 'Copiada';
  @override
  String get use => 'Úsala';
  @override
  String basicNote({required Object id}) =>
      'O con Basic auth: el usuario es ${id} y la contraseña el resto de la key. …/runs/RUN_ID/events sigue una ejecución hasta que termina.';
  @override
  String get done => 'Listo';
  @override
  String deleteTitle({required Object name}) => '¿Borrar la key ${name}?';
  @override
  String get deleteConfirm =>
      'Lo que la use recibe un 401 desde ahora. Las ejecuciones que lanzó se quedan en el registro. No se puede deshacer: para dar acceso de nuevo, crea otra key.';
  @override
  String deleted({required Object name}) => 'Key ${name} borrada';
  @override
  String saved({required Object name}) => 'Key ${name} guardada';
  @override
  late final AppTexts$apiKeys$group$es group = AppTexts$apiKeys$group$es._(
    _root,
  );
  @override
  late final AppTexts$apiKeys$action$es action = AppTexts$apiKeys$action$es._(
    _root,
  );
  @override
  late final AppTexts$apiKeys$perm$es perm = AppTexts$apiKeys$perm$es._(_root);
}

// Path: alerts
class AppTexts$alerts$es implements AppTexts$alerts$en {
  AppTexts$alerts$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Alertas';
  @override
  String get description => 'Quién se entera cuando un backup falla.';
  @override
  String get info =>
      'Cada ejecución fallida de este workspace se envía a todas las alertas activas.';
  @override
  String get create => 'Nueva alerta';
  @override
  String get search => 'Buscar alertas';
  @override
  String get columnName => 'Nombre';
  @override
  String get columnType => 'Tipo';
  @override
  String get columnSendsTo => 'Envía a';
  @override
  String get columnLastSend => 'Último envío';
  @override
  String get columnStatus => 'Estado';
  @override
  String get webhook => 'Webhook';
  @override
  String get email => 'Correo';
  @override
  String get webhookSub =>
      'Un POST con un JSON a una URL: Slack, Discord, ntfy o la tuya';
  @override
  String get emailSub => 'Por tu servidor SMTP';
  @override
  String get active => 'Activa';
  @override
  String get inactive => 'Inactiva';
  @override
  String get sent => 'Enviada';
  @override
  String get failed => 'Falló';
  @override
  String get nothingSent => 'Nada enviado todavía';
  @override
  String get justNow => 'ahora mismo';
  @override
  String minutesAgo({required Object n}) => 'hace ${n} min';
  @override
  String hoursAgo({required Object n}) => 'hace ${n} h';
  @override
  String daysAgo({required Object n}) => 'hace ${n} d';
  @override
  String get sendTest => 'Enviar prueba';
  @override
  String get sendAgain => 'Enviar de nuevo';
  @override
  String get sending => 'Enviando…';
  @override
  String get enable => 'Activar';
  @override
  String get disable => 'Desactivar';
  @override
  String enabled({required Object name}) => 'Alerta ${name} activada';
  @override
  String disabled({required Object name}) => 'Alerta ${name} desactivada';
  @override
  String created({required Object name}) => 'Alerta ${name} creada';
  @override
  String saved({required Object name}) => 'Alerta ${name} guardada';
  @override
  String deleted({required Object name}) => 'Alerta ${name} eliminada';
  @override
  String testSent({required Object name}) => 'Prueba enviada por ${name}';
  @override
  String testFailed({required Object name, required Object error}) =>
      'La prueba de ${name} falló: ${error}';
  @override
  String get testFailedTitle => 'No se pudo enviar';
  @override
  String testOk({required Object host}) => '${host} la aceptó';
  @override
  String get notTestedYet => 'Todavía sin probar';
  @override
  String get testIdle =>
      'Envía un mensaje de prueba corto, en el idioma de la consola.';
  @override
  String get testToContinue => 'Envía una prueba que funcione para continuar';
  @override
  String get notChanged => 'Sin cambios: no hace falta probar';
  @override
  String get emptyTitle => 'Todavía no hay alertas';
  @override
  String get emptyDescription => 'Nadie se entera cuando un backup falla.';
  @override
  String deleteTitle({required Object name}) => '¿Eliminar la alerta ${name}?';
  @override
  String get deleteConfirm =>
      'Deja de avisar cuando un backup falla. Sus ajustes y su secreto guardados se borran de este workspace.';
  @override
  String get filterType => 'Tipo';
  @override
  String get filterStatus => 'Estado';
  @override
  String get newTitle => 'Nueva alerta';
  @override
  String get editTitle => 'Editar alerta';
  @override
  String get formDescription => 'Avisa a alguien cuando un backup falla.';
  @override
  String get createButton => 'Crear alerta';
  @override
  String get stepType => 'Nombre y tipo';
  @override
  String get stepConnection => 'Conexión';
  @override
  String get stepMessage => 'Mensaje y guardar';
  @override
  String get name => 'Nombre';
  @override
  String get nameHint => 'Slack de ops';
  @override
  String get nameHelp => 'Cómo aparece en la lista de alertas.';
  @override
  String get typeTitle => '¿Cómo se envía?';
  @override
  String get webhookTitle => '¿A dónde se envía?';
  @override
  String get url => 'URL';
  @override
  String get urlHelp =>
      'Es secreta: se guarda cifrada y no se vuelve a mostrar. La lista muestra solo su host.';
  @override
  String get urlInvalid => 'No es una URL (https://host/ruta)';
  @override
  String get webhookNote =>
      'Dumpling envía un POST con un JSON: el workspace, la ejecución y su error, y una frase que Slack y Discord muestran.';
  @override
  String get savedKeep => 'Guardada. Déjala vacía para mantenerla.';
  @override
  String get emailTitle => '¿Qué servidor lo envía?';
  @override
  String get mailServices => 'Servicios de correo comunes';
  @override
  String get mailServicesNote =>
      'Elige uno para rellenarlo. Gmail, Yahoo e iCloud piden una contraseña de aplicación, no la de la cuenta.';
  @override
  String get credentialsTitle => 'Credenciales de la cuenta';
  @override
  String get senderTitle => '¿De quién y para quién?';
  @override
  String get host => 'Host SMTP';
  @override
  String get port => 'Puerto';
  @override
  String get portInvalid => 'De 1 a 65535';
  @override
  String get security => 'Seguridad';
  @override
  String get securityStarttls => 'STARTTLS';
  @override
  String get securityTls => 'TLS';
  @override
  String get securityNone => 'Ninguna';
  @override
  String get starttlsHelp =>
      'Empieza en claro y pasa a TLS antes de enviar la contraseña. Normalmente el puerto 587.';
  @override
  String get tlsHelp =>
      'Cifrada desde el primer byte. Normalmente el puerto 465.';
  @override
  String get noneWarning =>
      'Sin cifrado la contraseña y el mensaje viajan en claro: solo para un servidor en una red de confianza.';
  @override
  String get username => 'Usuario';
  @override
  String get password => 'Contraseña';
  @override
  String get passwordHelp => 'Se guarda cifrada y no se vuelve a mostrar.';
  @override
  String get from => 'De';
  @override
  String get fromName => 'Nombre del remitente';
  @override
  String get to => 'Para';
  @override
  String get toHelp => 'Separa varias direcciones con comas.';
  @override
  String get emailInvalid => 'No es una dirección de correo';
  @override
  String get messageTitle => '¿Qué dice?';
  @override
  String get subject => 'Asunto';
  @override
  String get message => 'Mensaje';
  @override
  String get messageHelp =>
      'Opcional: vacío envía el texto por defecto. Lo que va entre llaves se reemplaza con los datos de la ejecución.';
  @override
  String get messageHelpEmail =>
      'Opcional: vacío envía el texto por defecto. Lo que va entre llaves se reemplaza con los datos de la ejecución, en el asunto y en el mensaje.';
  @override
  String get preview => 'Vista previa';
  @override
  String get exampleError => 'Could not connect: connection refused';
  @override
  String get placeholdersIntro =>
      'Cada placeholder se reemplaza con los datos de la ejecución que falló.';
  @override
  late final AppTexts$alerts$placeholderHelp$es placeholderHelp =
      AppTexts$alerts$placeholderHelp$es._(_root);
}

// Path: activity
class AppTexts$activity$es implements AppTexts$activity$en {
  AppTexts$activity$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Actividad';
  @override
  String get description =>
      'Qué cambió en este workspace y quién lo cambió, cada prueba de conexión y cada alerta enviada. Horas en UTC, tu hora local debajo.';
  @override
  String get search => 'Buscar por qué, objeto o quién';
  @override
  String get newTag => 'Nuevo';
  @override
  String get view => 'Ver';
  @override
  String get kept => 'La actividad se conserva 90 días.';
  @override
  String get newestOnly => 'Solo se muestran los 200 eventos más recientes.';
  @override
  String get emptyTitle => 'Todavía no pasó nada';
  @override
  String get emptyDescription =>
      'Los cambios, las pruebas de conexión y las alertas aparecen aquí a medida que pasan.';
  @override
  String get copyId => 'Copiar el id de este evento';
  @override
  String changes({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} cambio',
        other: '${n} cambios',
      );
  @override
  String failures({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} fallo',
        other: '${n} fallos',
      );
  @override
  String get kind => 'Tipo';
  @override
  String get who => 'Quién';
  @override
  String get object => 'Objeto';
  @override
  String get kindChange => 'Cambio';
  @override
  String get kindCheck => 'Prueba de conexión';
  @override
  String get kindAlert => 'Alerta';
  @override
  String get kindRetention => 'Retención';
  @override
  String get kindChanges => 'Cambios';
  @override
  String get kindChecks => 'Pruebas de conexión';
  @override
  String get kindAlerts => 'Alertas';
  @override
  String get admin => 'Admin';
  @override
  String get api => 'API';
  @override
  String get apiKeys => 'API keys';
  @override
  String get dumpling => 'Dumpling';
  @override
  String get pipelineEditor => 'Editor del pipeline';
  @override
  String beforeRun({required Object name}) =>
      'Antes de la ejecución de ${name}';
  @override
  String afterFailedRun({required Object name}) =>
      'Tras la ejecución fallida de ${name}';
  @override
  String afterRun({required Object name}) => 'Tras la ejecución de ${name}';
  @override
  String get sources => 'Orígenes';
  @override
  String get destinations => 'Destinos';
  @override
  String get configs => 'Configs';
  @override
  String get alerts => 'Alertas';
  @override
  String get workspace => 'Workspace';
  @override
  String get source => 'Origen';
  @override
  String get destination => 'Destino';
  @override
  String get config => 'Config';
  @override
  String get alert => 'Alerta';
  @override
  String get apiKey => 'API key';
  @override
  String get sourceCreated => 'Origen creado';
  @override
  String get sourceUpdated => 'Origen actualizado';
  @override
  String get sourceDeleted => 'Origen eliminado';
  @override
  String get destinationCreated => 'Destino creado';
  @override
  String get destinationUpdated => 'Destino actualizado';
  @override
  String get destinationDeleted => 'Destino eliminado';
  @override
  String get configCreated => 'Config creada';
  @override
  String get configUpdated => 'Config actualizada';
  @override
  String get configDeleted => 'Config eliminada';
  @override
  String get alertCreated => 'Alerta creada';
  @override
  String get alertUpdated => 'Alerta actualizada';
  @override
  String get alertDeleted => 'Alerta eliminada';
  @override
  String get apiKeyCreated => 'API key creada';
  @override
  String get apiKeyUpdated => 'API key actualizada';
  @override
  String get apiKeyDeleted => 'API key eliminada';
  @override
  String get alertEnabled => 'Alerta activada';
  @override
  String get alertDisabled => 'Alerta desactivada';
  @override
  String get activeToInactive => 'Activa → inactiva';
  @override
  String get inactiveToActive => 'Inactiva → activa';
  @override
  String get workspaceUpdated => 'Workspace actualizado';
  @override
  String get workspaceImported => 'Workspace importado';
  @override
  String imported({
    required Object sources,
    required Object destinations,
    required Object configs,
    required Object runs,
  }) =>
      '${sources} orígenes · ${destinations} destinos · ${configs} configs · ${runs} ejecuciones';
  @override
  String get configDeletedSub => 'Sus ejecuciones quedan en el registro';
  @override
  String get testPassed => 'Prueba de conexión correcta';
  @override
  String get testFailed => 'Prueba de conexión fallida';
  @override
  String get checkPassed => 'Prueba de conexión correcta';
  @override
  String get checkFailed => 'Prueba de conexión fallida';
  @override
  String get alertSent => 'Alerta enviada';
  @override
  String get alertNotSent => 'Alerta no enviada';
  @override
  String get alertTest => 'Mensaje de prueba';
  @override
  String get retentionDeleted => 'Backups eliminados por la retención';
  @override
  String keepLast({required Object n}) => 'conservar los últimos ${n}';
  @override
  String keepDays({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: 'conservar ${n} día',
        other: 'conservar ${n} días',
      );
  @override
  String backups({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} backup',
        other: '${n} backups',
      );
  @override
  String get when => 'Cuándo';
  @override
  String get duration => 'Duración';
  @override
  String get sentTo => 'Enviada a';
  @override
  String get retention => 'Retención';
  @override
  String get whatChanged => 'Qué cambió';
  @override
  String get field => 'Campo';
  @override
  String get before => 'Antes';
  @override
  String get after => 'Después';
  @override
  String get hidden => 'Oculto';
  @override
  String get changed => 'Cambiado';
  @override
  String get deletedValue => 'Eliminado';
  @override
  String get secretsNote =>
      'Los secretos nunca se muestran: solo que cambiaron.';
  @override
  String get keyNote => 'La key en sí nunca se guarda ni se muestra.';
  @override
  String get configDeletedNote =>
      'Sus ejecuciones quedan en el registro; sus backups, en el destino.';
  @override
  String get retentionNote => 'Un backup eliminado no se puede recuperar.';
  @override
  String get viaEditor => 'Guardado desde el editor del pipeline.';
  @override
  String get connected => 'Conectado';
  @override
  String get couldNotConnect => 'No se pudo conectar';
  @override
  String get sent => 'Enviada';
  @override
  String get notSent => 'No enviada';
  @override
  String get previousCheck => 'Prueba anterior';
  @override
  String get checkRule =>
      'Una ejecución registra su prueba solo cuando cambia el resultado; cada prueba manual se registra.';
  @override
  String get openSource => 'Abrir origen';
  @override
  String get openDestination => 'Abrir destino';
  @override
  String get openEditor => 'Abrir en el editor del pipeline';
  @override
  String get openAlerts => 'Editar alerta';
  @override
  String get openApiKeys => 'Abrir API keys';
  @override
  String get viewRun => 'Ver ejecución';
  @override
  String shownOf({required Object shown, required Object total}) =>
      '${shown} de ${total} eventos';
  @override
  late final AppTexts$activity$fields$es fields = AppTexts$activity$fields$es._(
    _root,
  );
}

// Path: workspaces.transfer
class AppTexts$workspaces$transfer$es
    implements AppTexts$workspaces$transfer$en {
  AppTexts$workspaces$transfer$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get import => 'Importar';
  @override
  String get exportAll => 'Exportar todos';
  @override
  String exportOf({required Object name}) => 'Exportar ${name} a un fichero';
  @override
  String exported({required Object file}) => 'Exportado a ${file}';
  @override
  String get importTitle => 'Importar workspaces';
  @override
  String get importDescription =>
      'Desde un fichero exportado por Dumpling. Sus workspaces se añaden a la lista; no se reemplaza nada.';
  @override
  String get drop => 'Suelta aquí el fichero exportado';
  @override
  String get dropHint => 'Un .json hecho con Exportar en Workspaces';
  @override
  String get choose => 'Elegir un fichero';
  @override
  String get change => 'Cambiar';
  @override
  String exportedAt({required Object time}) => 'exportado ${time}';
  @override
  String get notAnExport =>
      'Este fichero no es una exportación de Dumpling: elige un .json hecho con Exportar en Workspaces.';
  @override
  String toAdd({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} workspace a añadir',
        other: '${n} workspaces a añadir',
      );
  @override
  String get as => 'como';
  @override
  String get nameTaken => 'Nombre en uso';
  @override
  String nRuns({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} ejecución',
        other: '${n} ejecuciones',
      );
  @override
  String get keyNote =>
      'Las credenciales vienen cifradas: solo funcionan con la misma SECRETS_ENCRYPTION_KEY del Dumpling que las exportó. El historial de ejecuciones trae su último mes.';
  @override
  String importCount({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: 'Importar ${n} workspace',
        other: 'Importar ${n} workspaces',
      );
  @override
  String imported({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} workspace importado',
        other: '${n} workspaces importados',
      );
}

// Path: workspaces.settings
class AppTexts$workspaces$settings$es
    implements AppTexts$workspaces$settings$en {
  AppTexts$workspaces$settings$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Ajustes del workspace';
  @override
  String get description => 'Aplica solo a este workspace';
  @override
  String get general => 'General';
  @override
  String get defaults => 'Valores por defecto de los configs nuevos';
  @override
  String get danger => 'Zona de peligro';
  @override
  String get created => 'Creado';
  @override
  String get id => 'ID del workspace';
  @override
  String get copyId => 'Copiar el ID del workspace';
  @override
  String get copied => 'Copiado';
  @override
  String get noDescription => 'Sin descripción';
  @override
  String get defaultsHint =>
      'Una conexión nueva en el canvas empieza con estos valores. Cada config puede cambiarlos.';
  @override
  String get schedule => 'Programación';
  @override
  String get cron => 'Cron';
  @override
  String get cronHelp => 'Siempre en UTC.';
  @override
  String get compression => 'Compresión';
  @override
  String get compressionNone => 'Ninguna';
  @override
  String get objectKey => 'Clave del objeto';
  @override
  String get objectKeyHelp =>
      'Relativa a la carpeta donde escribe cada config, sin extensión.';
  @override
  String get unsaved => 'Tienes cambios sin guardar';
  @override
  String get discard => 'Descartar';
  @override
  String get saved => 'Guardado';
  @override
  String get deleteTitle => 'Eliminar este workspace';
  @override
  String get deleteDescription =>
      'Elimina su canvas, orígenes, destinos, configs e historial de ejecuciones. Los archivos de backup que ya están en tus buckets se quedan donde están.';
  @override
  String get deleteButton => 'Eliminar workspace';
  @override
  String deleteConfirmTitle({required Object name}) => '¿Eliminar «${name}»?';
  @override
  String deleteConfirm({required Object what}) =>
      'Se eliminan ${what} y su historial de ejecuciones. Los backups programados se detienen al momento. No se puede deshacer.';
  @override
  String nSources({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} origen',
        other: '${n} orígenes',
      );
  @override
  String nDestinations({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} destino',
        other: '${n} destinos',
      );
  @override
  String nConfigs({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: '${n} config',
        other: '${n} configs',
      );
  @override
  String get typeBefore => 'Escribe';
  @override
  String get typeAfter => 'para confirmar';
  @override
  String deleted({required Object name}) => 'Workspace ${name} eliminado';
}

// Path: destinations.perms
class AppTexts$destinations$perms$es implements AppTexts$destinations$perms$en {
  AppTexts$destinations$perms$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Permisos';
  @override
  String get write => 'Escribir';
  @override
  String get delete => 'Eliminar';
  @override
  String get read => 'Leer';
  @override
  String get allowed => 'Permitido';
  @override
  String get denied => 'Denegado';
  @override
  String get unknown => 'Sin comprobar';
  @override
  String get writeFor => 'Necesario para los backups';
  @override
  String get deleteFor => 'Necesario para la retención';
  @override
  String get readFor => 'Necesario para descargar un backup';
  @override
  String get deleteDenied => 'La retención no puede eliminar aquí';
  @override
  String get readDenied => 'Los backups no se pueden descargar';
  @override
  String get readLater =>
      'Todavía no se puede comprobar: aún no se ha escrito ningún backup aquí';
  @override
  String get checks => 'Comprobaciones';
  @override
  String get writeHow => 'inicia y aborta una subida multiparte';
  @override
  String get readHow => 'lee el primer byte del backup más reciente';
  @override
  String get readHowLater =>
      'se comprueba cuando se haya escrito un backup aquí';
  @override
  String get deleteHow => 'pide eliminar una clave que no existe';
}

// Path: destinations.typeSub
class AppTexts$destinations$typeSub$es
    implements AppTexts$destinations$typeSub$en {
  AppTexts$destinations$typeSub$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get s3 => 'Cualquier almacenamiento compatible con S3';
  @override
  String get gdrive => 'Unidad o carpeta compartida';
  @override
  String get dropbox => 'Carpeta de la app';
  @override
  String get azure => 'Contenedor de almacenamiento';
  @override
  String get sftp => 'Cualquier servidor SSH';
}

// Path: canvas.runStatus
class AppTexts$canvas$runStatus$es implements AppTexts$canvas$runStatus$en {
  AppTexts$canvas$runStatus$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get success => 'Correcta';
  @override
  String get failed => 'Fallida';
  @override
  String get running => 'En curso';
  @override
  String get queued => 'En cola';
}

// Path: canvas.frequency
class AppTexts$canvas$frequency$es implements AppTexts$canvas$frequency$en {
  AppTexts$canvas$frequency$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get hourly => 'Cada hora';
  @override
  String get daily => 'Diaria';
  @override
  String get weekly => 'Semanal';
  @override
  String get cron => 'Cron';
}

// Path: canvas.keys
class AppTexts$canvas$keys$es implements AppTexts$canvas$keys$en {
  AppTexts$canvas$keys$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get space => 'Espacio';
  @override
  String get del => 'Supr';
  @override
  String get ctrl => 'Ctrl';
  @override
  String get esc => 'Esc';
}

// Path: canvas.shortcuts
class AppTexts$canvas$shortcuts$es implements AppTexts$canvas$shortcuts$en {
  AppTexts$canvas$shortcuts$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Atajos';
  @override
  String get hide => 'Ocultar atajos';
  @override
  String get moveCanvas => 'Mover el canvas';
  @override
  String get drag => ' + arrastrar';
  @override
  String get connect => 'Conectar';
  @override
  String get dragFromPort => 'arrastra desde un puerto';
  @override
  String get options => 'Opciones';
  @override
  String get rightClick => 'clic derecho';
  @override
  String get clickIt => 'clic en ella + ';
  @override
  String get zoom => 'Zoom';
  @override
  String get scroll => 'rueda';
  @override
  String get zoomInOut => 'Acercar / alejar';
  @override
  String get center => 'Centrar el canvas';
  @override
  String get reset => 'Volver a 100%';
  @override
  String get moveWithKeys => 'Mover con teclas';
  @override
  String get closeConfig => 'Cerrar la config';
  @override
  String get toggle => 'Mostrar / ocultar atajos';
}

// Path: canvas.view
class AppTexts$canvas$view$es implements AppTexts$canvas$view$en {
  AppTexts$canvas$view$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get settings => 'Ajustes del canvas';
  @override
  String get toggleShortcuts => 'Mostrar u ocultar atajos (?)';
  @override
  String get center => 'Centrar';
  @override
  String get centerTooltip => 'Centrar el canvas (F)';
  @override
  String get zoomOut => 'Alejar (−)';
  @override
  String get reset => 'Volver a 100% (0)';
  @override
  String get zoomIn => 'Acercar (+)';
  @override
  String get settingsTitle => 'Canvas';
  @override
  String get ctrlZoom => 'Mantén Ctrl para hacer zoom';
  @override
  String get ctrlZoomOn => 'La rueda mueve el canvas, Ctrl + rueda hace zoom';
  @override
  String get ctrlZoomOff => 'La rueda siempre hace zoom';
}

// Path: canvas.inspector
class AppTexts$canvas$inspector$es implements AppTexts$canvas$inspector$en {
  AppTexts$canvas$inspector$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get configName => 'Nombre de la config';
  @override
  String get doubleCompression =>
      'El formato custom (pg_dump -Fc) ya va comprimido: gzip apenas lo reduce.';
  @override
  String get nameHelp =>
      'Se muestra en el canvas, en Backups y en el registro de ejecuciones.';
  @override
  String get frequency => 'Frecuencia';
  @override
  String get review => 'Revisión';
  @override
  String get source => 'Origen';
  @override
  String get destination => 'Destino';
  @override
  String get nextRunOnSave => 'Se calcula al guardar';
  @override
  String get cronHelp =>
      'minuto hora día mes día-de-la-semana, en UTC. Cada hora, diaria y semanal lo escriben por ti.';
  @override
  String get cronInvalid =>
      'No es una expresión cron válida (minuto hora día mes día-de-la-semana)';
  @override
  String get enabled => 'Activa';
  @override
  String get enabledOn => 'Se ejecuta según su programación';
  @override
  String get enabledOff => 'Desactivada: solo se ejecuta con Ejecutar ahora';
  @override
  String get compressionNone => 'Ninguna';
  @override
  String get objectKeySlash => 'La clave del objeto no puede empezar por /';
  @override
  String get objectKeyExtension =>
      'Omite la extensión: se agrega según el formato del dump y la compresión';
  @override
  String get objectKeyDots =>
      'La clave del objeto no puede tener carpetas . o ..';
  @override
  String get schedule => 'Nombre y programación';
  @override
  String get cron => 'Cron';
  @override
  String get timeZone => 'Zona horaria';
  @override
  String get nextRun => 'Próxima ejecución';
  @override
  String get output => 'Salida';
  @override
  String get objectKey => 'Clave del objeto';
  @override
  String get placeholders => 'Qué escribe cada placeholder';
  @override
  String get placeholdersIntro =>
      'Cada placeholder se reemplaza cuando empieza el backup. Las fechas y horas van en UTC.';
  @override
  late final AppTexts$canvas$inspector$placeholderHelp$es placeholderHelp =
      AppTexts$canvas$inspector$placeholderHelp$es._(_root);
  @override
  String get placeholdersOther =>
      'Cualquier otro texto entre llaves se escribe tal cual.';
  @override
  String get cronInfo => 'Cómo leer una expresión cron';
  @override
  String get cronInfoIntro =>
      'Cinco campos separados por espacios, siempre en UTC.';
  @override
  late final AppTexts$canvas$inspector$cronField$es cronField =
      AppTexts$canvas$inspector$cronField$es._(_root);
  @override
  late final AppTexts$canvas$inspector$cronExample$es cronExample =
      AppTexts$canvas$inspector$cronExample$es._(_root);
  @override
  String get cronInfoSyntax =>
      '* es cualquier valor, */n cada n, a-b un rango y a,b una lista.';
  @override
  String get connectDestination =>
      'Conecta un destino para elegir dónde se guarda.';
  @override
  String relativeToFolder({required String folder}) =>
      'Relativa a la carpeta ${folder}. La extensión se agrega según el formato del dump y la compresión.';
  @override
  String relativeToRoot({required String bucket}) =>
      'Relativa a la raíz de ${bucket}. La extensión se agrega según el formato del dump y la compresión.';
  @override
  String get compression => 'Compresión';
  @override
  String get writes => 'La próxima ejecución escribe';
  @override
  String get missingSource => 'Nada: conecta un origen.';
  @override
  String get missingDestination => 'Nada: conecta un destino.';
  @override
  String get missingBoth => 'Nada: conecta un origen y un destino.';
  @override
  String get noSource => 'sin origen';
  @override
  String get advanced => 'Avanzado';
  @override
  String get advancedHint =>
      'Ajustes avanzados: los valores por defecto sirven para la mayoría de los backups. Cámbialos solo si sabes lo que hacen.';
  @override
  String get retention => 'Retención';
  @override
  String get retentionOff => 'Desactivada: se conservan todos los backups';
  @override
  String get retentionOn =>
      'Elimina los backups viejos después de cada backup correcto';
  @override
  String get keepLast => 'Conservar los últimos';
  @override
  String get keepLastUnit => 'backups';
  @override
  String get keepDays => 'Conservar durante';
  @override
  String get keepDaysUnit => 'días';
  @override
  String get keepInvalid => 'Un número entero, 1 o más';
  @override
  String get retentionRule =>
      'Un backup se elimina solo cuando queda fuera de las dos reglas; una vacía no cuenta. El backup más reciente nunca se elimina.';
  @override
  String get retentionApplies =>
      'Se aplica después del próximo backup correcto. Un backup eliminado no se puede recuperar.';
  @override
  String retentionCount({required num n}) =>
      (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(
        n,
        one: 'El próximo backup eliminará ${n} backup.',
        other: 'El próximo backup eliminará ${n} backups.',
      );
  @override
  String retentionDenied({required Object name}) =>
      '${name} no puede eliminar objetos (su última prueba: s3:DeleteObject denegado). No se elimina nada hasta que pueda.';
  @override
  String retentionUntested({required Object name}) =>
      'Todavía no se sabe si ${name} puede eliminar objetos: prueba el destino.';
  @override
  String get retentionNone => 'Desactivada';
  @override
  String retentionLast({required Object n}) => 'Últimos ${n} backups';
  @override
  String retentionDays({required Object n}) => '${n} días';
  @override
  String retentionTooltip({required Object summary}) => 'Retención: ${summary}';
  @override
  String get noDestination => 'sin destino';
}

// Path: canvas.columns
class AppTexts$canvas$columns$es implements AppTexts$canvas$columns$en {
  AppTexts$canvas$columns$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get sources => 'Orígenes';
  @override
  String get configs => 'Config · una por conexión';
  @override
  String get destinations => 'Destinos';
}

// Path: canvas.testRun
class AppTexts$canvas$testRun$es implements AppTexts$canvas$testRun$en {
  AppTexts$canvas$testRun$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get button => 'Probar';
  @override
  String get help =>
      'Comprueba que cada flujo completo podría ejecutarse, sin hacer backups: cada origen conecta y pg_dump puede respaldarlo, cada destino acepta escrituras en sus carpetas.';
  @override
  String ok({required int n}) => 'Todo funciona: ${n} comprobaciones correctas';
  @override
  String failed({required String list}) =>
      'Fallaron algunas comprobaciones: ${list}';
  @override
  String get nothing =>
      'Nada que probar: primero conecta un origen a un destino.';
}

// Path: canvas.run
class AppTexts$canvas$run$es implements AppTexts$canvas$run$en {
  AppTexts$canvas$run$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get button => 'Ejecutar ahora';
  @override
  String done({required String name, required String size}) =>
      'Backup ${name} terminado: ${size}';
  @override
  String failed({required String name, required String error}) =>
      'Backup ${name} falló: ${error}';
}

// Path: canvas.guide
class AppTexts$canvas$guide$es implements AppTexts$canvas$guide$en {
  AppTexts$canvas$guide$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Tu primer backup';
  @override
  String get source => 'Agrega un origen';
  @override
  String get sourceHelp => 'La base de datos a respaldar.';
  @override
  String get destination => 'Agrega un destino';
  @override
  String get destinationHelp => 'El bucket donde van los backups.';
  @override
  String get connect => 'Conéctalos';
  @override
  String get connectHelp =>
      'Arrastra desde el puerto del origen hasta una carpeta o el bucket: se crea una config entre ellos. Luego guarda.';
  @override
  String get create => 'Crear uno';
  @override
  String place({required String name}) => 'Colocar ${name}';
}

// Path: apiKeys.group
class AppTexts$apiKeys$group$es implements AppTexts$apiKeys$group$en {
  AppTexts$apiKeys$group$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get workspace => 'WORKSPACE';
  @override
  String get sources => 'ORÍGENES';
  @override
  String get destinations => 'DESTINOS';
  @override
  String get configs => 'CONFIGS';
  @override
  String get runs => 'EJECUCIONES';
  @override
  String get canvas => 'LIENZO';
  @override
  String get activity => 'ACTIVIDAD';
}

// Path: apiKeys.action
class AppTexts$apiKeys$action$es implements AppTexts$apiKeys$action$en {
  AppTexts$apiKeys$action$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get list => 'Listar';
  @override
  String get view => 'Ver';
  @override
  String get create => 'Crear';
  @override
  String get edit => 'Editar';
  @override
  String get delete => 'Borrar';
  @override
  String get test => 'Probar';
  @override
  String get run => 'Ejecutar';
  @override
  String get save => 'Guardar';
  @override
  String get download => 'Descargar';
}

// Path: apiKeys.perm
class AppTexts$apiKeys$perm$es implements AppTexts$apiKeys$perm$en {
  AppTexts$apiKeys$perm$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get workspaceGet =>
      'Ver el nombre, la descripción y los valores por defecto del workspace';
  @override
  String get workspaceUpdate =>
      'Cambiar el nombre, la descripción, el color y los valores por defecto del workspace';
  @override
  String get sourceList => 'Listar los orígenes y su estado';
  @override
  String get sourceGet => 'Ver un origen: su conexión, sin la contraseña';
  @override
  String get sourceCreate => 'Agregar orígenes';
  @override
  String get sourceUpdate => 'Cambiar un origen: su conexión y su contraseña';
  @override
  String get sourceDelete => 'Borrar orígenes que ninguna config usa';
  @override
  String get sourceTest => 'Probar la conexión de un origen';
  @override
  String get destinationList => 'Listar los destinos y sus carpetas';
  @override
  String get destinationGet =>
      'Ver un destino: su bucket, sin la clave secreta';
  @override
  String get destinationCreate => 'Agregar destinos';
  @override
  String get destinationUpdate =>
      'Cambiar un destino: su bucket, credenciales y carpetas';
  @override
  String get destinationDelete => 'Borrar destinos que ninguna config usa';
  @override
  String get destinationTest => 'Probar la conexión de un destino';
  @override
  String get configList =>
      'Listar las configs, con su última y próxima ejecución';
  @override
  String get configGet =>
      'Ver una config: programación, carpeta, nombre del archivo, compresión';
  @override
  String get configCreate => 'Agregar configs entre un origen y un destino';
  @override
  String get configUpdate =>
      'Cambiar una config: programación, carpeta, nombre del archivo, activa';
  @override
  String get configDelete =>
      'Borrar configs (su historial de ejecuciones se queda)';
  @override
  String get configRun =>
      'Lanzar un backup ahora, con una etiqueta opcional; espera su turno si la config ya se ejecuta';
  @override
  String get runList => 'Listar las ejecuciones del registro';
  @override
  String get runGet =>
      'Ver una ejecución, su log, y seguirla hasta que termine';
  @override
  String get runDownload =>
      'Descargar el archivo de un backup: contiene todos los datos de su base de datos';
  @override
  String get canvasGet =>
      'Leer el lienzo completo: nodos, configs y dónde están';
  @override
  String get canvasSave =>
      'Guardar el lienzo completo: puede agregar, cambiar y borrar orígenes, destinos y configs';
  @override
  String get eventList =>
      'Ver la actividad: los cambios, las pruebas de conexión y las retenciones (no las alertas ni las keys)';
}

// Path: alerts.placeholderHelp
class AppTexts$alerts$placeholderHelp$es
    implements AppTexts$alerts$placeholderHelp$en {
  AppTexts$alerts$placeholderHelp$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get workspace => 'Slug del workspace';
  @override
  String get config => 'Nombre del config que falló';
  @override
  String get source => 'Nombre de su origen';
  @override
  String get destination => 'Nombre de su destino';
  @override
  String get error => 'Por qué falló la ejecución';
  @override
  String get runId => 'Id de la ejecución';
  @override
  String get startedAt =>
      'Cuándo empezó la ejecución, en UTC (2026-12-04T03:00:00.000Z)';
  @override
  String get duration => 'Cuánto duró la ejecución, en segundos (12 s)';
}

// Path: activity.fields
class AppTexts$activity$fields$es implements AppTexts$activity$fields$en {
  AppTexts$activity$fields$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get name => 'Nombre';
  @override
  String get type => 'Tipo';
  @override
  String get description => 'Descripción';
  @override
  String get color => 'Color';
  @override
  String get enabled => 'Activa';
  @override
  String get host => 'Host';
  @override
  String get port => 'Puerto';
  @override
  String get database => 'Base de datos';
  @override
  String get username => 'Usuario';
  @override
  String get password => 'Contraseña';
  @override
  String get sslMode => 'SSL';
  @override
  String get dumpFormat => 'Formato del dump';
  @override
  String get endpoint => 'Endpoint';
  @override
  String get bucket => 'Bucket';
  @override
  String get region => 'Región';
  @override
  String get accessKeyId => 'Access key ID';
  @override
  String get secretAccessKey => 'Secret access key';
  @override
  String get pathStyle => 'URLs path-style';
  @override
  String get folders => 'Carpetas';
  @override
  String get source => 'Origen';
  @override
  String get destination => 'Destino';
  @override
  String get folder => 'Carpeta';
  @override
  String get schedule => 'Programación';
  @override
  String get compression => 'Compresión';
  @override
  String get objectKey => 'Object key';
  @override
  String get keepLast => 'Conservar los últimos';
  @override
  String get keepDays => 'Conservar durante (días)';
  @override
  String get permissions => 'Permisos';
  @override
  String get configs => 'Configs';
  @override
  String get url => 'URL';
  @override
  String get to => 'Para';
  @override
  String get subject => 'Asunto';
  @override
  String get message => 'Mensaje';
  @override
  String get from => 'De';
}

// Path: canvas.inspector.placeholderHelp
class AppTexts$canvas$inspector$placeholderHelp$es
    implements AppTexts$canvas$inspector$placeholderHelp$en {
  AppTexts$canvas$inspector$placeholderHelp$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get year => 'Año, cuatro dígitos (2026)';
  @override
  String get month => 'Mes, dos dígitos (01-12)';
  @override
  String get day => 'Día del mes, dos dígitos (01-31)';
  @override
  String get hour => 'Hora, dos dígitos (00-23)';
  @override
  String get minute => 'Minuto, dos dígitos (00-59)';
  @override
  String get db => 'Nombre de la base de datos respaldada';
  @override
  String get runId =>
      'Id de la ejecución, distinto cada vez. Solo se escribe donde lo pongas: sin él, dos backups con la misma clave se sobrescriben.';
}

// Path: canvas.inspector.cronField
class AppTexts$canvas$inspector$cronField$es
    implements AppTexts$canvas$inspector$cronField$en {
  AppTexts$canvas$inspector$cronField$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get minute => 'minuto (0–59)';
  @override
  String get hour => 'hora (0–23)';
  @override
  String get day => 'día del mes (1–31)';
  @override
  String get month => 'mes (1–12)';
  @override
  String get weekday => 'día de la semana (0–6, domingo = 0)';
}

// Path: canvas.inspector.cronExample
class AppTexts$canvas$inspector$cronExample$es
    implements AppTexts$canvas$inspector$cronExample$en {
  AppTexts$canvas$inspector$cronExample$es._(this._root);

  final AppTextsEs _root; // ignore: unused_field

  // Translations
  @override
  String get hourly => 'Cada hora, en punto';
  @override
  String get quarter => 'Cada 15 minutos';
  @override
  String get daily => 'Todos los días a las 02:00';
  @override
  String get sundays => 'Los domingos a las 03:00';
  @override
  String get monthly => 'El día 1 de cada mes a las 01:30';
}

/// The flat map containing all translations for locale <es>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on AppTextsEs {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
          'app.name' => 'Dumpling',
          'app.needMoreSpace' => 'Se necesita más espacio',
          'app.initErrorTitle' => 'La consola no pudo arrancar',
          'app.initErrorHint' => 'Comprueba que el servicio está en marcha y se puede alcanzar, y vuelve a intentarlo.',
          'app.splashText' => 'Conectando con el servicio de backups…',
          'app.version' => ({
            required Object version,
          }) => 'Dumpling v${version}',
          'common.longName' => 'Los nombres largos se cortan en el canvas: uno más corto se lee mejor.',
          'common.loading' => 'Cargando',
          'common.error' => 'Error',
          'common.tryAgain' => 'Reintentar',
          'common.cancel' => 'Cancelar',
          'common.close' => 'Cerrar',
          'common.required' => 'Requerido',
          'common.optional' => '(opcional)',
          'common.filters' => 'Filtros',
          'common.clearAll' => 'Limpiar todo',
          'common.done' => 'Listo',
          'common.copied' => 'Copiado',
          'common.all' => 'Todos',
          'common.selected' => 'Elegido',
          'common.soon' => 'Pronto',
          'common.edit' => 'Editar',
          'common.duplicate' => 'Duplicar',
          'common.delete' => 'Eliminar',
          'common.add' => 'Agregar',
          'common.clickToAdd' => 'Clic para agregar',
          'common.saving' => 'Guardando…',
          'common.saveChanges' => 'Guardar cambios',
          'common.noMatches' => 'Nada coincide con tu búsqueda',
          'common.clearSearch' => 'Limpiar búsqueda y filtros',
          'common.dragToReorder' => 'Arrastra para ordenar',
          'common.clearToReorder' =>
            'Quita la búsqueda y los filtros para ordenar',
          'common.shownOf' => ({
            required Object shown,
            required Object total,
          }) => '${shown} de ${total}',
          'common.optionsFor' => ({
            required Object name,
          }) => 'Opciones de ${name}',
          'common.viewDetails' => 'Ver detalle',
          'common.refresh' => 'Actualizar',
          'common.listView' => 'Lista',
          'common.gridView' => 'Cuadrícula',
          'common.back' => 'Atrás',
          'common.next' => 'Siguiente',
          'common.stepOf' => ({
            required Object n,
            required Object total,
          }) => 'Paso ${n} de ${total}',
          'common.backupCount' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} backup',
                  other: '${n} backups',
                ),
          'time.utc' => ({required Object time}) => '${time} UTC',
          'time.local' => ({required Object time}) => '${time} local',
          'errors.requestCancelled' => 'La petición al servidor fue cancelada',
          'errors.receiveTimeout' =>
            'Tiempo de espera agotado al recibir datos del servidor',
          'errors.sendTimeout' =>
            'Tiempo de espera agotado al enviar datos al servidor',
          'errors.badCertificate' => 'Certificado inválido',
          'errors.validation' => 'Error de validación',
          'errors.server' => 'Error del servidor',
          'errors.unknown' => 'Error desconocido',
          'errors.pageNotFound' => 'Esta página no existe.',
          'errors.pageMissing' => 'Esta página no existe',
          'errors.pageMissingHint' => 'El backup, el origen o el workspace pueden haberse borrado, o el enlace está mal.',
          'errors.goToBackups' => 'Ir a Backups',
          'errors.switchWorkspace' => 'Cambiar de workspace',
          'errors.offlineTitle' => 'Conexión perdida',
          'errors.offlineBanner' =>
            'No hay conexión con el servidor de Dumpling.',
          'errors.offlineKept' => 'Se muestra lo que se cargó antes; los backups siguen corriendo en el servidor.',
          'errors.retryingIn' => ({
            required int seconds,
          }) => 'Reintentando en ${seconds} s…',
          'errors.retryNow' => 'Reintentar ahora',
          'errors.offline' => ({
            required String url,
          }) => 'No se puede conectar con el servicio de Dumpling en ${url}. Revisa que esté corriendo e inténtalo de nuevo.',
          'nav.switchWorkspace' => ({
            required Object name,
          }) => '${name} · cambiar de workspace',
          'nav.workspaces' => 'Workspaces',
          'nav.backups' => 'Backups',
          'nav.canvas' => 'Editor del pipeline',
          'nav.sources' => 'Orígenes',
          'nav.destinations' => 'Destinos',
          'nav.runs' => 'Registro de ejecuciones',
          'nav.apiKeys' => 'API keys',
          'nav.alerts' => 'Alertas',
          'nav.activity' => 'Actividad',
          'nav.failedRuns' => ({
            required Object count,
          }) => '${count} con fallos',
          'nav.language' => ({required Object name}) => 'Idioma: ${name}',
          'nav.expand' => 'Expandir menú',
          'nav.collapse' => 'Contraer menú',
          'nav.logout' => 'Cerrar sesión',
          'auth.title' => 'Inicia sesión',
          'auth.description' => 'Gestiona los backups de tus bases de datos.',
          'auth.username' => 'Usuario',
          'auth.usernameHint' => 'Escribe tu usuario',
          'auth.password' => 'Contraseña',
          'auth.passwordHint' => 'Escribe tu contraseña',
          'auth.showPassword' => 'Mostrar contraseña',
          'auth.hidePassword' => 'Ocultar contraseña',
          'auth.button' => 'Iniciar sesión',
          'auth.signingIn' => 'Iniciando sesión…',
          'auth.failedHint' => 'Revisa ambos e inténtalo de nuevo.',
          'auth.retryIn' =>
            ({required num minutes}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  minutes,
                  one: 'Vuelve a intentarlo en ${minutes} minuto.',
                  other: 'Vuelve a intentarlo en ${minutes} minutos.',
                ),
          'auth.envHint' =>
            'El usuario y la contraseña se definen en el servidor con',
          'auth.envHintAnd' => 'y',
          'auth.tagline' => 'Backups',
          'auth.taglineAccent' => 'sin esfuerzo',
          'auth.tagLightweight' => 'Ligero',
          'auth.tagCanvas' => 'Canvas drag & drop',
          'auth.tagWinter' => 'Hecho con Winter',
          'auth.expiredTitle' => 'Tu sesión expiró',
          'auth.expiredDescription' => 'Tu sesión terminó tras 12 horas. Inicia sesión de nuevo para seguir donde lo dejaste.',
          'auth.toSignInPage' => 'Ir a la página de inicio de sesión',
          'colors.none' => 'Sin color',
          'colors.custom' => 'Color personalizado',
          'colors.apply' => 'Aplicar',
          'colors.saturationBrightness' => 'Saturación y brillo',
          'colors.hue' => 'Tono',
          'colors.contrast' => ({
            required Object ratio,
          }) => 'Inicial blanca sobre este color: ${ratio}:1',
          'colors.contrastLow' => ({
            required Object ratio,
          }) => 'Poco contraste con la inicial blanca (${ratio}:1). Costará leerla.',
          'colors.hexInvalid' =>
            'Escribe un color HEX de 6 dígitos, por ejemplo #0E7490',
          'colors.violet' => 'Violeta',
          'colors.blue' => 'Azul',
          'colors.teal' => 'Verde azulado',
          'colors.green' => 'Verde',
          'colors.amber' => 'Ámbar',
          'colors.red' => 'Rojo',
          'colors.pink' => 'Rosa',
          'colors.slate' => 'Pizarra',
          'workspaces.title' => 'Workspaces',
          'workspaces.description' => 'Cada workspace es independiente: su propio canvas, orígenes, destinos y backups.',
          'workspaces.create' => 'Nuevo workspace',
          'workspaces.createHint' =>
            'Un canvas nuevo para otro entorno, cliente o proyecto.',
          'workspaces.current' => 'Actual',
          'workspaces.copySlug' => ({
            required String name,
          }) => 'Copiar el slug de ${name}: el workspace en las URLs de la API',
          'workspaces.sources' => 'Orígenes',
          'workspaces.destinations' => 'Destinos',
          'workspaces.backups' => 'Backups',
          'workspaces.noBackups' => 'Todavía sin backups',
          'workspaces.healthy' => 'Todo en orden',
          'workspaces.failing' => ({
            required Object count,
          }) => '${count} con fallos',
          'workspaces.running' => 'Ejecutándose ahora',
          'workspaces.lastRun' => ({
            required Object time,
          }) => 'Última ejecución ${time}',
          'workspaces.noRuns' => 'Todavía sin ejecuciones',
          'workspaces.openCanvas' => 'Abrir canvas',
          'workspaces.switchAndOpen' => 'Cambiar y abrir canvas',
          'workspaces.formTitle' => 'Nuevo workspace',
          'workspaces.formDescription' => 'Los workspaces no comparten nada: cada uno tiene su propio canvas, conexiones, backups e historial de ejecuciones.',
          'workspaces.name' => 'Nombre',
          'workspaces.nameHint' => 'p. ej. Staging',
          'workspaces.descriptionLabel' => 'Descripción',
          'workspaces.descriptionHint' => 'Para qué es este workspace',
          'workspaces.color' => 'Color',
          'workspaces.emptyCanvas' =>
            'Un workspace nuevo empieza con el canvas vacío.',
          'workspaces.createButton' => 'Crear workspace',
          'workspaces.creating' => 'Creando…',
          'workspaces.created' => ({
            required Object name,
          }) => 'Workspace ${name} creado',
          'workspaces.settingsOf' => ({
            required Object name,
          }) => 'Ajustes de ${name}',
          'workspaces.transfer.import' => 'Importar',
          'workspaces.transfer.exportAll' => 'Exportar todos',
          'workspaces.transfer.exportOf' => ({
            required Object name,
          }) => 'Exportar ${name} a un fichero',
          'workspaces.transfer.exported' => ({
            required Object file,
          }) => 'Exportado a ${file}',
          'workspaces.transfer.importTitle' => 'Importar workspaces',
          'workspaces.transfer.importDescription' => 'Desde un fichero exportado por Dumpling. Sus workspaces se añaden a la lista; no se reemplaza nada.',
          'workspaces.transfer.drop' => 'Suelta aquí el fichero exportado',
          'workspaces.transfer.dropHint' =>
            'Un .json hecho con Exportar en Workspaces',
          'workspaces.transfer.choose' => 'Elegir un fichero',
          'workspaces.transfer.change' => 'Cambiar',
          'workspaces.transfer.exportedAt' => ({
            required Object time,
          }) => 'exportado ${time}',
          'workspaces.transfer.notAnExport' => 'Este fichero no es una exportación de Dumpling: elige un .json hecho con Exportar en Workspaces.',
          'workspaces.transfer.toAdd' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} workspace a añadir',
                  other: '${n} workspaces a añadir',
                ),
          'workspaces.transfer.as' => 'como',
          'workspaces.transfer.nameTaken' => 'Nombre en uso',
          'workspaces.transfer.nRuns' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} ejecución',
                  other: '${n} ejecuciones',
                ),
          'workspaces.transfer.keyNote' => 'Las credenciales vienen cifradas: solo funcionan con la misma SECRETS_ENCRYPTION_KEY del Dumpling que las exportó. El historial de ejecuciones trae su último mes.',
          'workspaces.transfer.importCount' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: 'Importar ${n} workspace',
                  other: 'Importar ${n} workspaces',
                ),
          'workspaces.transfer.imported' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} workspace importado',
                  other: '${n} workspaces importados',
                ),
          'workspaces.settings.title' => 'Ajustes del workspace',
          'workspaces.settings.description' => 'Aplica solo a este workspace',
          'workspaces.settings.general' => 'General',
          'workspaces.settings.defaults' =>
            'Valores por defecto de los configs nuevos',
          'workspaces.settings.danger' => 'Zona de peligro',
          'workspaces.settings.created' => 'Creado',
          'workspaces.settings.id' => 'ID del workspace',
          'workspaces.settings.copyId' => 'Copiar el ID del workspace',
          'workspaces.settings.copied' => 'Copiado',
          'workspaces.settings.noDescription' => 'Sin descripción',
          'workspaces.settings.defaultsHint' => 'Una conexión nueva en el canvas empieza con estos valores. Cada config puede cambiarlos.',
          'workspaces.settings.schedule' => 'Programación',
          'workspaces.settings.cron' => 'Cron',
          'workspaces.settings.cronHelp' => 'Siempre en UTC.',
          'workspaces.settings.compression' => 'Compresión',
          'workspaces.settings.compressionNone' => 'Ninguna',
          'workspaces.settings.objectKey' => 'Clave del objeto',
          'workspaces.settings.objectKeyHelp' =>
            'Relativa a la carpeta donde escribe cada config, sin extensión.',
          'workspaces.settings.unsaved' => 'Tienes cambios sin guardar',
          'workspaces.settings.discard' => 'Descartar',
          'workspaces.settings.saved' => 'Guardado',
          'workspaces.settings.deleteTitle' => 'Eliminar este workspace',
          'workspaces.settings.deleteDescription' => 'Elimina su canvas, orígenes, destinos, configs e historial de ejecuciones. Los archivos de backup que ya están en tus buckets se quedan donde están.',
          'workspaces.settings.deleteButton' => 'Eliminar workspace',
          'workspaces.settings.deleteConfirmTitle' => ({
            required Object name,
          }) => '¿Eliminar «${name}»?',
          'workspaces.settings.deleteConfirm' => ({
            required Object what,
          }) => 'Se eliminan ${what} y su historial de ejecuciones. Los backups programados se detienen al momento. No se puede deshacer.',
          'workspaces.settings.nSources' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} origen',
                  other: '${n} orígenes',
                ),
          'workspaces.settings.nDestinations' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} destino',
                  other: '${n} destinos',
                ),
          'workspaces.settings.nConfigs' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} config',
                  other: '${n} configs',
                ),
          'workspaces.settings.typeBefore' => 'Escribe',
          'workspaces.settings.typeAfter' => 'para confirmar',
          'workspaces.settings.deleted' => ({
            required Object name,
          }) => 'Workspace ${name} eliminado',
          'connections.notTested' => 'Sin probar',
          'connections.notTestedYet' => 'Todavía sin probar',
          'connections.testing' => 'Probando…',
          'connections.test' => 'Probar conexión',
          'connections.testAgain' => 'Probar de nuevo',
          'connections.testToContinue' => 'Prueba la conexión para continuar',
          'connections.connected' => 'Conectado',
          'connections.incompatible' => 'Incompatible',
          'connections.incompatibleTitle' =>
            'Conectó, pero el servidor es más nuevo que la herramienta de dump',
          'connections.incompatibleSub' => ({
            required Object server,
            required Object tool,
          }) => 'Servidor ${server} · ${tool}. Actualiza la herramienta de dump donde corre Dumpling.',
          'connections.toolMissing' => 'Falta la herramienta',
          'connections.toolMissingTitle' => 'Conectó, pero la herramienta de dump no está instalada donde corre Dumpling',
          'connections.unreachable' => 'Sin conexión',
          'connections.failedTitle' => 'No se pudo conectar',
          'connections.lastCheck' => 'Última prueba',
          'connections.checkTitle' => 'Prueba de conexión',
          'connections.checkNote' => 'Antes de cada ejecución y al probarla',
          'connections.checksTitle' => 'Pruebas de conexión',
          'connections.checksRule' =>
            'Cada prueba, y la de una ejecución cuando cambia el resultado',
          'connections.allInActivity' => 'Todas en Actividad',
          'connections.byTest' => ({
            required Object name,
          }) => 'Prueba · ${name}',
          'connections.byRun' => ({
            required Object name,
          }) => 'Ejecución · ${name}',
          'connections.connection' => 'Conexión',
          'connections.editConnection' => 'Editar conexión',
          'sources.title' => 'Orígenes',
          'sources.description' => 'Lo que respalda este workspace: bases de datos PostgreSQL, y el propio workspace.',
          'sources.create' => 'Nuevo origen',
          'sources.search' => 'Buscar orígenes',
          'sources.columnName' => 'Nombre',
          'sources.columnType' => 'Tipo',
          'sources.columnHost' => 'Host',
          'sources.columnBackups' => 'Backups',
          'sources.columnStatus' => 'Estado',
          'sources.emptyTitle' => 'Todavía no hay orígenes',
          'sources.emptyDescription' =>
            'Conecta una base de datos para respaldarla.',
          'sources.inUse' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: 'Lo usa ${n} backup. Quítalo primero.',
                  other: 'Lo usan ${n} backups. Quítalos primero.',
                ),
          'sources.deleteTitle' => ({
            required Object name,
          }) => '¿Eliminar el origen ${name}?',
          'sources.deleteConfirm' => 'Ningún backup lo usa. Su conexión y su contraseña guardadas se borran de este workspace.',
          'sources.deleted' => ({
            required Object name,
          }) => 'Origen ${name} eliminado',
          'sources.newTitle' => 'Nuevo origen',
          'sources.editTitle' => 'Editar origen',
          'sources.formDescription' => 'Conecta lo que quieres respaldar.',
          'sources.stepType' => 'Nombre y tipo',
          'sources.stepConnection' => 'Conexión',
          'sources.stepOptions' => 'Opciones y guardar',
          'sources.typeTitle' => '¿Qué quieres respaldar?',
          'sources.connectionTitle' => '¿Cómo se conecta Dumpling?',
          'sources.optionsTitle' => 'Opciones y guardar',
          'sources.name' => 'Nombre',
          'sources.nameHint' => 'p. ej. orders-db',
          'sources.nameHelp' => 'Cómo aparece en el canvas, en Backups y en el registro de ejecuciones.',
          'sources.copyName' => ({required Object name}) => '${name}-copia',
          'sources.connectWith' => 'Conectar con',
          'sources.byFields' => 'Campos',
          'sources.byUrl' => 'URL de conexión',
          'sources.host' => 'Host',
          'sources.port' => 'Puerto',
          'sources.portInvalid' => 'De 1 a 65535',
          'sources.database' => 'Base de datos',
          'sources.username' => 'Usuario',
          'sources.password' => 'Contraseña',
          'sources.passwordKeepHint' =>
            'Vacía mantiene la guardada (mismo servidor y usuario)',
          'sources.passwordHelp' => 'Usa un rol de solo lectura. Se guarda cifrada y no se vuelve a mostrar.',
          'sources.connectionUrl' => 'URL de conexión',
          'sources.urlHelp' => 'La contraseña de la URL se guarda cifrada y no se vuelve a mostrar.',
          'sources.urlHelpEditing' => 'Si la URL no trae contraseña, se mantiene la guardada mientras no cambien el host, la base y el usuario.',
          'sources.urlInvalid' =>
            'Usa el formato postgresql://usuario:contraseña@host:5432/base',
          'sources.dumpFormat' => 'Formato del dump',
          'sources.formatCustom' => 'Custom (pg_dump -Fc)',
          'sources.formatPlain' => 'SQL plano',
          'sources.sslMode' => 'TLS',
          'sources.sslRequire' => 'Obligatorio',
          'sources.sslDisable' => 'Desactivado',
          'sources.sslRequireHelp' => 'La conexión va cifrada (sin comprobar el certificado) y la contraseña nunca viaja en claro.',
          'sources.sslDisableWarning' => 'Sin TLS la contraseña y los datos viajan en claro: solo para una base de datos en una red de confianza.',
          'sources.testIdle' => 'Revisa el usuario, el acceso a la base de datos y el TLS de arriba.',
          'sources.testedTlsOn' => '✓ Probada · TLS activo',
          'sources.testedTlsOff' => '✓ Probada · sin TLS',
          'sources.connectedAs' => ({
            required Object user,
          }) => 'Conectado como ${user}',
          'sources.createButton' => 'Crear origen',
          'sources.created' => ({
            required Object name,
          }) => 'Origen ${name} creado',
          'sources.saved' => ({
            required Object name,
          }) => 'Origen ${name} guardado',
          'sources.detailDescription' => ({
            required Object type,
          }) => 'Una base de datos ${type} que este workspace respalda.',
          'sources.statBackups' => 'Backups',
          'sources.statDestinations' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  zero: 'ninguno aún',
                  one: 'en ${n} destino',
                  other: 'en ${n} destinos',
                ),
          'sources.statLastBackup' => 'Último backup',
          'sources.sectionUses' => 'Backups de este origen',
          'sources.openEditor' => 'Abrir editor',
          'sources.noUses' => 'Ningún backup lo usa todavía. Conéctalo a un destino en el editor de pipelines.',
          'sources.columnBackup' => 'Backup',
          'sources.columnSchedule' => 'Horario',
          'sources.columnLastRun' => 'Última ejecución',
          'sources.columnNextRun' => 'Siguiente',
          'sources.cronUtc' => 'cron · UTC',
          'sources.paused' => 'En pausa',
          'sources.neverRun' => 'Aún no se ejecuta',
          'sources.passwordStored' => '•••••••• · guardada cifrada',
          'sources.dumplingTool' => 'este workspace',
          'sources.thisDumpling' => 'Este Dumpling',
          'sources.dumplingConnectionTitle' => 'Nada que conectar',
          'sources.dumplingConnectionHelp' => 'Este origen es el propio workspace: su backup es el mismo archivo que Exportar (el canvas, las credenciales cifradas tal como se guardan y las ejecuciones del último mes), escrito en un destino según su horario como cualquier otro backup.',
          'sources.dumplingTestIdle' =>
            'No hay servidor al que llegar: siempre conecta.',
          'sources.dumplingOptionsHelp' => 'Nada que elegir: el archivo es un .json que Importar, en Workspaces, restaura con la misma SECRETS_ENCRYPTION_KEY. Quien pueda leer el bucket lee sus hosts, usuarios y registros de ejecución; las contraseñas siguen cifradas.',
          'sources.tested' => '✓ Probada',
          'sources.dumplingDescription' => 'La exportación de este workspace, respaldada como una base de datos.',
          'destinations.title' => 'Destinos',
          'destinations.description' =>
            'Donde este workspace escribe los backups: buckets S3.',
          'destinations.create' => 'Nuevo destino',
          'destinations.search' => 'Buscar destinos',
          'destinations.columnName' => 'Nombre',
          'destinations.columnType' => 'Tipo',
          'destinations.columnEndpoint' => 'Endpoint',
          'destinations.columnBackups' => 'Backups',
          'destinations.columnStatus' => 'Estado',
          'destinations.bucketRoot' => 'Raíz del bucket',
          'destinations.folderCount' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} carpeta',
                  other: '${n} carpetas',
                ),
          'destinations.showFolders' => ({
            required Object name,
          }) => 'Mostrar las carpetas de ${name}',
          'destinations.hideFolders' => ({
            required Object name,
          }) => 'Ocultar las carpetas de ${name}',
          'destinations.emptyTitle' => 'Todavía no hay destinos',
          'destinations.emptyDescription' =>
            'Agrega un bucket donde escribir los backups.',
          'destinations.inUse' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: 'Lo usa ${n} backup. Quítalo primero.',
                  other: 'Lo usan ${n} backups. Quítalos primero.',
                ),
          'destinations.deleteTitle' => ({
            required Object name,
          }) => '¿Eliminar el destino ${name}?',
          'destinations.deleteConfirm' => 'Ningún backup lo usa. Su conexión y sus llaves guardadas se borran de este workspace. Los archivos que ya están en el bucket se quedan ahí.',
          'destinations.deleted' => ({
            required Object name,
          }) => 'Destino ${name} eliminado',
          'destinations.noFolders' =>
            'Sin carpetas · la raíz del bucket es el único punto de conexión',
          'destinations.folderUsed' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} backup',
                  other: '${n} backups',
                ),
          'destinations.notUsedYet' => 'Sin usar',
          'destinations.deleteFolder' => ({
            required Object path,
          }) => 'Eliminar la carpeta ${path}',
          'destinations.folderLocked' =>
            'La usan backups. Reconéctalos primero.',
          'destinations.addFolder' => 'Agregar carpeta',
          'destinations.folderHint' => '/nombre-carpeta',
          'destinations.folderEmpty' => 'Escribe el nombre de la carpeta',
          'destinations.folderInvalid' =>
            'Minúsculas, dígitos, - . _ y / entre ellos',
          'destinations.folderRepeated' => 'Esa carpeta ya existe',
          'destinations.folderAdded' => ({
            required Object path,
          }) => 'Carpeta ${path} agregada',
          'destinations.folderDeleted' => ({
            required Object path,
          }) => 'Carpeta ${path} eliminada',
          'destinations.newTitle' => 'Nuevo destino',
          'destinations.editTitle' => 'Editar destino',
          'destinations.formDescription' =>
            'Elige dónde se escriben los backups.',
          'destinations.stepType' => 'Nombre y tipo',
          'destinations.stepConnection' => 'Conexión',
          'destinations.stepFolders' => 'Carpetas',
          'destinations.typeTitle' => '¿A dónde van los backups?',
          'destinations.connectionTitle' => '¿Cómo se conecta Dumpling?',
          'destinations.foldersTitle' => 'Carpetas',
          'destinations.name' => 'Nombre',
          'destinations.nameHint' => 'p. ej. bucket-backups',
          'destinations.nameHelp' => 'Cómo aparece en el canvas y en Backups.',
          'destinations.copyName' => ({
            required Object name,
          }) => '${name}-copia',
          'destinations.endpoint' => 'Endpoint',
          'destinations.endpointHelp' => 'Cualquier URL compatible con S3. Para AWS usa https://s3.<región>.amazonaws.com.',
          'destinations.bucket' => 'Bucket',
          'destinations.region' => 'Región',
          'destinations.accessKeyId' => 'Access key ID',
          'destinations.secretKey' => 'Secret key',
          'destinations.secretKeepHint' =>
            'Vacía mantiene la guardada (mismo endpoint y bucket)',
          'destinations.secretHelp' =>
            'Se guarda cifrada y no se vuelve a mostrar.',
          'destinations.pathStyle' => 'Direcciones path-style',
          'destinations.pathStyleHelp' =>
            'La necesitan casi todos los servidores S3 propios.',
          'destinations.permissions' => 'Permisos: s3:PutObject y s3:AbortMultipartUpload para los backups, s3:DeleteObject para la retención y s3:GetObject para descargar un backup.',
          'destinations.perms.title' => 'Permisos',
          'destinations.perms.write' => 'Escribir',
          'destinations.perms.delete' => 'Eliminar',
          'destinations.perms.read' => 'Leer',
          'destinations.perms.allowed' => 'Permitido',
          'destinations.perms.denied' => 'Denegado',
          'destinations.perms.unknown' => 'Sin comprobar',
          'destinations.perms.writeFor' => 'Necesario para los backups',
          'destinations.perms.deleteFor' => 'Necesario para la retención',
          'destinations.perms.readFor' => 'Necesario para descargar un backup',
          'destinations.perms.deleteDenied' =>
            'La retención no puede eliminar aquí',
          'destinations.perms.readDenied' =>
            'Los backups no se pueden descargar',
          'destinations.perms.readLater' => 'Todavía no se puede comprobar: aún no se ha escrito ningún backup aquí',
          'destinations.perms.checks' => 'Comprobaciones',
          'destinations.perms.writeHow' =>
            'inicia y aborta una subida multiparte',
          'destinations.perms.readHow' =>
            'lee el primer byte del backup más reciente',
          'destinations.perms.readHowLater' =>
            'se comprueba cuando se haya escrito un backup aquí',
          'destinations.perms.deleteHow' =>
            'pide eliminar una clave que no existe',
          'destinations.foldersHelp' => 'Opcionales. Cada carpeta es un punto de conexión del canvas; con carpetas, la raíz del bucket no lo es. Cada carpeta nueva se prueba antes de guardar.',
          'destinations.testIdle' => 'Dumpling inicia y cancela una subida multipart en la raíz del bucket; no queda nada en el bucket.',
          'destinations.foldersPending' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} carpeta sin probar todavía.',
                  other: '${n} carpetas sin probar todavía.',
                ),
          'destinations.foldersAllChecked' =>
            'Se puede escribir en todas las carpetas.',
          'destinations.foldersRootCheckedShort' =>
            'La raíz del bucket se probó en el paso 2.',
          'destinations.folderWritable' => 'Con escritura',
          'destinations.folderNotChecked' => 'Sin probar',
          'destinations.foldersRootChecked' => 'Sin carpetas: los backups van a la raíz del bucket, ya probada en el paso 2.',
          'destinations.checkFolders' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: 'Probar ${n} carpeta',
                  other: 'Probar ${n} carpetas',
                ),
          'destinations.checkAgain' => 'Probar de nuevo',
          'destinations.checkingFolders' => 'Probando…',
          'destinations.checkFoldersToSave' =>
            'Prueba las carpetas nuevas para guardar',
          'destinations.connectedSub' => ({
            required Object bucket,
          }) => '${bucket} · no quedó nada en el bucket',
          'destinations.rootWritable' => '✓ Raíz con escritura',
          'destinations.createButton' => 'Crear destino',
          'destinations.created' => ({
            required Object name,
          }) => 'Destino ${name} creado',
          'destinations.saved' => ({
            required Object name,
          }) => 'Destino ${name} guardado',
          'destinations.detailDescription' =>
            'Un bucket donde este workspace escribe backups.',
          'destinations.statBackups' => 'Backups',
          'destinations.statBackupsSub' => 'escriben aquí',
          'destinations.statFolders' => 'Carpetas',
          'destinations.statFoldersSub' => 'puntos de conexión',
          'destinations.sectionFolders' => 'Carpetas',
          'destinations.columnFolder' => 'Carpeta',
          'destinations.columnWrittenBy' => 'Lo escribe',
          'destinations.accessKey' => 'Access key',
          'destinations.on' => 'Sí',
          'destinations.off' => 'No',
          'destinations.typeSub.s3' =>
            'Cualquier almacenamiento compatible con S3',
          'destinations.typeSub.gdrive' => 'Unidad o carpeta compartida',
          'destinations.typeSub.dropbox' => 'Carpeta de la app',
          'destinations.typeSub.azure' => 'Contenedor de almacenamiento',
          'destinations.typeSub.sftp' => 'Cualquier servidor SSH',
          'canvas.description' => 'Conecta orígenes con destinos para armar los backups de este workspace.',
          'canvas.save' => 'Guardar canvas',
          'canvas.saved' => 'Canvas guardado',
          'canvas.unsavedTitle' => '¿Descartar los cambios?',
          'canvas.unsavedDescription' =>
            'El canvas tiene cambios sin guardar. Si sales, se descartan.',
          'canvas.discard' => 'Descartar',
          'canvas.newConfig' => 'Nueva config',
          'canvas.removeFromCanvas' => 'Quitar del canvas',
          'canvas.allSourcesPlaced' => 'Todos los orígenes están en el canvas',
          'canvas.allDestinationsPlaced' =>
            'Todos los destinos están en el canvas',
          'canvas.workspaceDefault' => 'Predeterminado del workspace',
          'canvas.neverRun' => 'Nunca se ha ejecutado',
          'canvas.disabled' => 'Desactivada',
          'canvas.orphans' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} config incompleta',
                  other: '${n} configs incompletas',
                ),
          'canvas.orphansHelp' => 'Solo se guardan los flujos completos (origen → config → destino). Las configs en ámbar se descartan al guardar; los orígenes y destinos se quedan.',
          'canvas.semantics' => 'Canvas. Mantén Espacio y arrastra para moverlo; clic derecho para opciones; las flechas lo mueven; Ctrl y la rueda hacen zoom; F lo centra; haz clic en una conexión y pulsa Supr para quitarla; Escape cierra la config',
          'canvas.addSource' => 'Origen',
          'canvas.addDestination' => 'Destino',
          'canvas.deleteConfig' => 'Eliminar config',
          'canvas.editConfig' => 'Editar config',
          'canvas.removeConnection' => 'Quitar conexión',
          'canvas.removeConnectionKey' => 'Quitar conexión (Supr)',
          'canvas.configHere' => 'La config se crea aquí',
          'canvas.releaseToCreate' => 'Suelta para crear la config',
          'canvas.dragToDestination' => 'Arrastra hasta un destino',
          'canvas.last' => 'Última',
          'canvas.next' => 'Próxima',
          'canvas.runStatus.success' => 'Correcta',
          'canvas.runStatus.failed' => 'Fallida',
          'canvas.runStatus.running' => 'En curso',
          'canvas.runStatus.queued' => 'En cola',
          'canvas.frequency.hourly' => 'Cada hora',
          'canvas.frequency.daily' => 'Diaria',
          'canvas.frequency.weekly' => 'Semanal',
          'canvas.frequency.cron' => 'Cron',
          'canvas.addFolder' => '+ Agregar carpeta',
          'canvas.addFolderTitle' => ({
            required String name,
          }) => 'Agregar una carpeta a ${name}',
          'canvas.addFolderDescription' => 'Cada carpeta es un punto de conexión. Se crea en el bucket al guardar el canvas.',
          'canvas.addFolderRoot' => 'Con la primera carpeta, la raíz del bucket deja de ser un punto de conexión: las configs que escriben ahí se desconectan.',
          'canvas.keys.space' => 'Espacio',
          'canvas.keys.del' => 'Supr',
          'canvas.keys.ctrl' => 'Ctrl',
          'canvas.keys.esc' => 'Esc',
          'canvas.shortcuts.title' => 'Atajos',
          'canvas.shortcuts.hide' => 'Ocultar atajos',
          'canvas.shortcuts.moveCanvas' => 'Mover el canvas',
          'canvas.shortcuts.drag' => ' + arrastrar',
          'canvas.shortcuts.connect' => 'Conectar',
          'canvas.shortcuts.dragFromPort' => 'arrastra desde un puerto',
          'canvas.shortcuts.options' => 'Opciones',
          'canvas.shortcuts.rightClick' => 'clic derecho',
          'canvas.shortcuts.clickIt' => 'clic en ella + ',
          'canvas.shortcuts.zoom' => 'Zoom',
          'canvas.shortcuts.scroll' => 'rueda',
          'canvas.shortcuts.zoomInOut' => 'Acercar / alejar',
          'canvas.shortcuts.center' => 'Centrar el canvas',
          'canvas.shortcuts.reset' => 'Volver a 100%',
          'canvas.shortcuts.moveWithKeys' => 'Mover con teclas',
          'canvas.shortcuts.closeConfig' => 'Cerrar la config',
          'canvas.shortcuts.toggle' => 'Mostrar / ocultar atajos',
          'canvas.view.settings' => 'Ajustes del canvas',
          'canvas.view.toggleShortcuts' => 'Mostrar u ocultar atajos (?)',
          'canvas.view.center' => 'Centrar',
          'canvas.view.centerTooltip' => 'Centrar el canvas (F)',
          'canvas.view.zoomOut' => 'Alejar (−)',
          'canvas.view.reset' => 'Volver a 100% (0)',
          'canvas.view.zoomIn' => 'Acercar (+)',
          'canvas.view.settingsTitle' => 'Canvas',
          'canvas.view.ctrlZoom' => 'Mantén Ctrl para hacer zoom',
          'canvas.view.ctrlZoomOn' =>
            'La rueda mueve el canvas, Ctrl + rueda hace zoom',
          'canvas.view.ctrlZoomOff' => 'La rueda siempre hace zoom',
          'canvas.inspector.configName' => 'Nombre de la config',
          'canvas.inspector.doubleCompression' => 'El formato custom (pg_dump -Fc) ya va comprimido: gzip apenas lo reduce.',
          'canvas.inspector.nameHelp' => 'Se muestra en el canvas, en Backups y en el registro de ejecuciones.',
          'canvas.inspector.frequency' => 'Frecuencia',
          'canvas.inspector.review' => 'Revisión',
          'canvas.inspector.source' => 'Origen',
          'canvas.inspector.destination' => 'Destino',
          'canvas.inspector.nextRunOnSave' => 'Se calcula al guardar',
          'canvas.inspector.cronHelp' => 'minuto hora día mes día-de-la-semana, en UTC. Cada hora, diaria y semanal lo escriben por ti.',
          'canvas.inspector.cronInvalid' => 'No es una expresión cron válida (minuto hora día mes día-de-la-semana)',
          'canvas.inspector.enabled' => 'Activa',
          'canvas.inspector.enabledOn' => 'Se ejecuta según su programación',
          'canvas.inspector.enabledOff' =>
            'Desactivada: solo se ejecuta con Ejecutar ahora',
          'canvas.inspector.compressionNone' => 'Ninguna',
          'canvas.inspector.objectKeySlash' =>
            'La clave del objeto no puede empezar por /',
          'canvas.inspector.objectKeyExtension' => 'Omite la extensión: se agrega según el formato del dump y la compresión',
          'canvas.inspector.objectKeyDots' =>
            'La clave del objeto no puede tener carpetas . o ..',
          'canvas.inspector.schedule' => 'Nombre y programación',
          'canvas.inspector.cron' => 'Cron',
          'canvas.inspector.timeZone' => 'Zona horaria',
          'canvas.inspector.nextRun' => 'Próxima ejecución',
          'canvas.inspector.output' => 'Salida',
          'canvas.inspector.objectKey' => 'Clave del objeto',
          'canvas.inspector.placeholders' => 'Qué escribe cada placeholder',
          'canvas.inspector.placeholdersIntro' => 'Cada placeholder se reemplaza cuando empieza el backup. Las fechas y horas van en UTC.',
          'canvas.inspector.placeholderHelp.year' =>
            'Año, cuatro dígitos (2026)',
          'canvas.inspector.placeholderHelp.month' =>
            'Mes, dos dígitos (01-12)',
          'canvas.inspector.placeholderHelp.day' =>
            'Día del mes, dos dígitos (01-31)',
          'canvas.inspector.placeholderHelp.hour' =>
            'Hora, dos dígitos (00-23)',
          'canvas.inspector.placeholderHelp.minute' =>
            'Minuto, dos dígitos (00-59)',
          'canvas.inspector.placeholderHelp.db' =>
            'Nombre de la base de datos respaldada',
          'canvas.inspector.placeholderHelp.runId' => 'Id de la ejecución, distinto cada vez. Solo se escribe donde lo pongas: sin él, dos backups con la misma clave se sobrescriben.',
          'canvas.inspector.placeholdersOther' =>
            'Cualquier otro texto entre llaves se escribe tal cual.',
          'canvas.inspector.cronInfo' => 'Cómo leer una expresión cron',
          'canvas.inspector.cronInfoIntro' =>
            'Cinco campos separados por espacios, siempre en UTC.',
          _ => null,
        } ??
        switch (path) {
          'canvas.inspector.cronField.minute' => 'minuto (0–59)',
          'canvas.inspector.cronField.hour' => 'hora (0–23)',
          'canvas.inspector.cronField.day' => 'día del mes (1–31)',
          'canvas.inspector.cronField.month' => 'mes (1–12)',
          'canvas.inspector.cronField.weekday' =>
            'día de la semana (0–6, domingo = 0)',
          'canvas.inspector.cronExample.hourly' => 'Cada hora, en punto',
          'canvas.inspector.cronExample.quarter' => 'Cada 15 minutos',
          'canvas.inspector.cronExample.daily' => 'Todos los días a las 02:00',
          'canvas.inspector.cronExample.sundays' => 'Los domingos a las 03:00',
          'canvas.inspector.cronExample.monthly' =>
            'El día 1 de cada mes a las 01:30',
          'canvas.inspector.cronInfoSyntax' =>
            '* es cualquier valor, */n cada n, a-b un rango y a,b una lista.',
          'canvas.inspector.connectDestination' =>
            'Conecta un destino para elegir dónde se guarda.',
          'canvas.inspector.relativeToFolder' => ({
            required String folder,
          }) => 'Relativa a la carpeta ${folder}. La extensión se agrega según el formato del dump y la compresión.',
          'canvas.inspector.relativeToRoot' => ({
            required String bucket,
          }) => 'Relativa a la raíz de ${bucket}. La extensión se agrega según el formato del dump y la compresión.',
          'canvas.inspector.compression' => 'Compresión',
          'canvas.inspector.writes' => 'La próxima ejecución escribe',
          'canvas.inspector.missingSource' => 'Nada: conecta un origen.',
          'canvas.inspector.missingDestination' => 'Nada: conecta un destino.',
          'canvas.inspector.missingBoth' =>
            'Nada: conecta un origen y un destino.',
          'canvas.inspector.noSource' => 'sin origen',
          'canvas.inspector.advanced' => 'Avanzado',
          'canvas.inspector.advancedHint' => 'Ajustes avanzados: los valores por defecto sirven para la mayoría de los backups. Cámbialos solo si sabes lo que hacen.',
          'canvas.inspector.retention' => 'Retención',
          'canvas.inspector.retentionOff' =>
            'Desactivada: se conservan todos los backups',
          'canvas.inspector.retentionOn' =>
            'Elimina los backups viejos después de cada backup correcto',
          'canvas.inspector.keepLast' => 'Conservar los últimos',
          'canvas.inspector.keepLastUnit' => 'backups',
          'canvas.inspector.keepDays' => 'Conservar durante',
          'canvas.inspector.keepDaysUnit' => 'días',
          'canvas.inspector.keepInvalid' => 'Un número entero, 1 o más',
          'canvas.inspector.retentionRule' => 'Un backup se elimina solo cuando queda fuera de las dos reglas; una vacía no cuenta. El backup más reciente nunca se elimina.',
          'canvas.inspector.retentionApplies' => 'Se aplica después del próximo backup correcto. Un backup eliminado no se puede recuperar.',
          'canvas.inspector.retentionCount' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: 'El próximo backup eliminará ${n} backup.',
                  other: 'El próximo backup eliminará ${n} backups.',
                ),
          'canvas.inspector.retentionDenied' => ({
            required Object name,
          }) => '${name} no puede eliminar objetos (su última prueba: s3:DeleteObject denegado). No se elimina nada hasta que pueda.',
          'canvas.inspector.retentionUntested' => ({
            required Object name,
          }) => 'Todavía no se sabe si ${name} puede eliminar objetos: prueba el destino.',
          'canvas.inspector.retentionNone' => 'Desactivada',
          'canvas.inspector.retentionLast' => ({
            required Object n,
          }) => 'Últimos ${n} backups',
          'canvas.inspector.retentionDays' => ({
            required Object n,
          }) => '${n} días',
          'canvas.inspector.retentionTooltip' => ({
            required Object summary,
          }) => 'Retención: ${summary}',
          'canvas.inspector.noDestination' => 'sin destino',
          'canvas.columns.sources' => 'Orígenes',
          'canvas.columns.configs' => 'Config · una por conexión',
          'canvas.columns.destinations' => 'Destinos',
          'canvas.folder' => 'Carpeta',
          'canvas.testRun.button' => 'Probar',
          'canvas.testRun.help' => 'Comprueba que cada flujo completo podría ejecutarse, sin hacer backups: cada origen conecta y pg_dump puede respaldarlo, cada destino acepta escrituras en sus carpetas.',
          'canvas.testRun.ok' => ({
            required int n,
          }) => 'Todo funciona: ${n} comprobaciones correctas',
          'canvas.testRun.failed' => ({
            required String list,
          }) => 'Fallaron algunas comprobaciones: ${list}',
          'canvas.testRun.nothing' =>
            'Nada que probar: primero conecta un origen a un destino.',
          'canvas.run.button' => 'Ejecutar ahora',
          'canvas.run.done' => ({
            required String name,
            required String size,
          }) => 'Backup ${name} terminado: ${size}',
          'canvas.run.failed' => ({
            required String name,
            required String error,
          }) => 'Backup ${name} falló: ${error}',
          'canvas.guide.title' => 'Tu primer backup',
          'canvas.guide.source' => 'Agrega un origen',
          'canvas.guide.sourceHelp' => 'La base de datos a respaldar.',
          'canvas.guide.destination' => 'Agrega un destino',
          'canvas.guide.destinationHelp' => 'El bucket donde van los backups.',
          'canvas.guide.connect' => 'Conéctalos',
          'canvas.guide.connectHelp' => 'Arrastra desde el puerto del origen hasta una carpeta o el bucket: se crea una config entre ellos. Luego guarda.',
          'canvas.guide.create' => 'Crear uno',
          'canvas.guide.place' => ({required String name}) => 'Colocar ${name}',
          'runs.title' => 'Registro de ejecuciones',
          'runs.download' => 'Descargar',
          'runs.deleted' => 'Eliminado',
          'runs.deletedOn' => ({
            required Object time,
          }) => 'Eliminado por la retención el ${time}',
          'runs.replaced' =>
            'Reemplazado por un backup posterior con la misma clave del objeto',
          'runs.missing' =>
            'Ya no está en el destino: se eliminó o se movió fuera de Dumpling',
          'runs.oldBackup' =>
            'Hecho antes de que los backups se pudieran descargar',
          'runs.readDenied' => ({
            required Object name,
          }) => '${name} no puede leer objetos: s3:GetObject denegado',
          'runs.destinationChanged' =>
            'Su destino se eliminó o ahora apunta a otro bucket',
          'runs.description' => 'Cada ejecución de backup de este workspace: programada, manual o por la API. Horas en UTC, tu hora local debajo.',
          'runs.search' => 'Buscar por backup, origen o destino',
          'runs.columnStatus' => 'Estado',
          'runs.columnStarted' => 'Inicio',
          'runs.columnDuration' => 'Duración',
          'runs.columnSize' => 'Tamaño',
          'runs.scheduled' => 'Programada',
          'runs.manual' => 'Manual',
          'runs.api' => 'API',
          'runs.emptyTitle' => 'Aún no hay ejecuciones',
          'runs.emptyDescription' => 'Los backups se ejecutan según su programación, o con Ejecutar ahora en el editor.',
          'runs.newestOnly' =>
            'Solo se muestran las 200 ejecuciones más recientes.',
          'runs.log' => 'Log (UTC)',
          'runs.copyLog' => 'Copiar log',
          'runs.logCopied' => 'Log copiado',
          'runs.copyRunId' => 'Copiar el id de esta ejecución',
          'runs.retryNow' => 'Reintentar ahora',
          'runs.runAgain' => 'Ejecutar de nuevo',
          'runs.runStarted' => ({
            required String name,
          }) => '${name} empezó: síguela en el registro de ejecuciones',
          'runs.logLive' =>
            'El log aparece aquí a medida que la ejecución lo escribe.',
          'runs.noLog' => 'Esta ejecución no tiene log.',
          'runs.today' => ({required String date}) => 'Hoy · ${date} (UTC)',
          'runs.yesterday' => ({
            required String date,
          }) => 'Ayer · ${date} (UTC)',
          'runs.day' => ({required String date}) => '${date} (UTC)',
          'runs.succeeded' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} correcta',
                  other: '${n} correctas',
                ),
          'runs.failedCount' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} fallida',
                  other: '${n} fallidas',
                ),
          'runs.savedIn' => ({
            required String size,
            required String duration,
          }) => '${size} en ${duration}',
          'runs.inProgress' => 'En curso',
          'runs.soFar' => ({
            required String size,
          }) => 'En curso · ${size} hasta ahora',
          'runs.soFarOf' => ({
            required Object percent,
            required Object size,
          }) => 'En curso · ~${percent} % · ${size} hasta ahora',
          'runs.columnStartedBy' => 'Iniciada por',
          'runs.sourceType' => 'Tipo de origen',
          'runs.destinationType' => 'Tipo de destino',
          'runs.queued' =>
            'En cola: empieza cuando termine la ejecución en curso',
          'runs.labelTooltip' => 'Etiqueta enviada con la ejecución',
          'runs.viewRun' => 'Ver ejecución',
          'runs.steps' => 'Pasos',
          'runs.stepConnect' => ({
            required String name,
          }) => 'Conectar con ${name}',
          'runs.stepDump' => ({
            required String name,
          }) => 'Volcar y subir a ${name}',
          'runs.stepSkipped' => 'Omitido',
          'runs.stepWaiting' => 'En espera',
          'runs.resultSuccess' => 'Backup guardado',
          'runs.resultFailed' => 'El backup falló',
          'runs.resultRunning' => 'En curso. Se actualiza solo.',
          'runs.resultQueued' =>
            'Empieza cuando termine la ejecución en curso de esta config.',
          'backups.title' => 'Backups',
          'backups.description' => 'Cada backup de este workspace, su última ejecución y la siguiente.',
          'backups.openEditor' => 'Abrir editor',
          'backups.newBackup' => 'Nuevo backup',
          'backups.healthy' => 'Correctos',
          'backups.healthySub' => 'la última ejecución salió bien',
          'backups.failing' => 'Con fallas',
          'backups.failingSub' => 'requieren atención',
          'backups.paused' => 'Pausado',
          'backups.nextBackupIn' => 'Próximo backup en',
          'backups.nothingScheduled' => 'Nada programado',
          'backups.updatingIn' => ({
            required Object seconds,
          }) => 'Actualizando en ${seconds}…',
          'backups.updating' => 'Actualizando…',
          'backups.search' => 'Buscar backups',
          'backups.columnStatus' => 'Estado',
          'backups.columnConfig' => 'Config',
          'backups.columnSource' => 'Origen',
          'backups.columnDestination' => 'Destino',
          'backups.columnSchedule' => 'Programación',
          'backups.everyHour' => 'Cada hora',
          'backups.everyHourAt' => ({
            required String minute,
          }) => 'Cada hora a los :${minute}',
          'backups.dailyAt' => ({
            required String time,
          }) => 'Diario a las ${time}',
          'backups.sundaysAt' => ({
            required String time,
          }) => 'Los domingos a las ${time}',
          'backups.everyHours' => ({required int n}) => 'Cada ${n} horas',
          'backups.columnLastRun' => 'Último backup',
          'backups.columnNextRun' => 'Próximo backup',
          'backups.allSources' => 'Todos los orígenes',
          'backups.allDestinations' => 'Todos los destinos',
          'backups.shown' => ({
            required Object shown,
            required Object total,
          }) => '${shown} de ${total} backups',
          'backups.showing' => ({
            required Object shown,
            required Object total,
          }) => 'Mostrando ${shown} de ${total} backups',
          'backups.timesNote' => ({
            required Object utc,
            required Object local,
          }) => 'Horas en UTC · ahora ${utc} (${local})',
          'backups.sort' => 'Orden:',
          'backups.sortBy' => 'Ordenar por',
          'backups.sortLast' => 'Último backup',
          'backups.sortLastSub' => 'El más reciente primero',
          'backups.sortLastOld' => 'Último backup',
          'backups.sortLastOldSub' => 'El más antiguo primero',
          'backups.sortNext' => 'Próximo backup',
          'backups.sortNextSub' => 'El más cercano primero',
          'backups.sortName' => 'Nombre del origen',
          'backups.sortNameSub' => 'De la A a la Z',
          'backups.sortManual' => 'Manual',
          'backups.sortManualSub' => 'Arrastra las filas para ordenarlas',
          'backups.inTime' => ({required Object time}) => 'en ${time}',
          'backups.startedAgo' => ({
            required Object time,
          }) => 'Empezó hace ${time}',
          'backups.startedAgoOf' => ({
            required Object time,
            required Object percent,
          }) => 'Empezó hace ${time} · ~${percent} %',
          'backups.runNowFor' => ({
            required Object name,
          }) => 'Ejecutar ${name} ahora',
          'backups.showRuns' => 'Ver las ejecuciones',
          'backups.hideRuns' => 'Ocultar las ejecuciones',
          'backups.moreFor' => ({
            required Object name,
          }) => 'Más acciones de ${name}',
          'backups.viewLastRun' => 'Ver la última ejecución',
          'backups.editConfig' => 'Editar config',
          'backups.deleteBackup' => 'Eliminar backup',
          'backups.recentRuns' => 'Ejecuciones recientes',
          'backups.copyConfigId' => 'Copiar id de la config',
          'backups.noRuns' => 'Aún no hay ejecuciones',
          'backups.viewLog' => 'Ver log',
          'backups.viewDetails' => 'Ver detalle',
          'backups.noFile' => 'No se escribió archivo',
          'backups.uploading' => 'Subiendo…',
          'backups.manual' => 'Manual',
          'backups.scheduled' => 'Programada',
          'backups.deleteTitle' => ({
            required Object name,
          }) => '¿Eliminar el backup ${name}?',
          'backups.deleteConfirm' => 'Su programación se detiene. Sus ejecuciones quedan en el registro y los archivos que ya están en el destino se quedan ahí.',
          'backups.deleted' => ({
            required Object name,
          }) => 'Backup ${name} eliminado',
          'backups.saved' => ({
            required Object name,
          }) => 'Backup ${name} guardado',
          'backups.emptyDescription' =>
            'Conecta un origen con un destino en el editor para crear uno.',
          'apiKeys.title' => 'API keys',
          'apiKeys.description' => 'Keys para que otros sistemas usen este workspace por la API: un pipeline de despliegue, un script, una integración.',
          'apiKeys.howTo' => 'Cómo usar una key',
          'apiKeys.create' => 'Nueva API key',
          'apiKeys.search' => 'Buscar keys por nombre o id',
          'apiKeys.columnName' => 'Nombre',
          'apiKeys.columnAccess' => 'Acceso',
          'apiKeys.columnConfigs' => 'Configs',
          'apiKeys.columnCreated' => 'Creada',
          'apiKeys.columnLastUsed' => 'Último uso',
          'apiKeys.permissionCount' => ({required Object n}) => '${n} permisos',
          'apiKeys.allConfigs' => 'Todas las configs',
          'apiKeys.configCount' => ({required Object n}) => '${n} configs',
          'apiKeys.everyConfig' =>
            'Todas las configs del workspace, también las nuevas',
          'apiKeys.neverUsed' => 'Sin usar',
          'apiKeys.ran' => ({required Object config}) => 'ejecutó ${config}',
          'apiKeys.footer' => 'Una key se muestra una sola vez, al crearla. No vencen: para renovar una, crea otra y borra la vieja. No forman parte de una exportación.',
          'apiKeys.emptyTitle' => 'Aún no hay API keys',
          'apiKeys.emptyDescription' => 'Una key deja que un pipeline u otro sistema use este workspace sin tu contraseña: ejecutar un backup antes de un despliegue y esperarlo, leer el registro de ejecuciones, agregar orígenes. Cada key hace solo lo que permitas.',
          'apiKeys.run' => 'Ejecutar backups',
          'apiKeys.runSub' => 'Lanza backups y sigue sus ejecuciones',
          'apiKeys.read' => 'Solo lectura',
          'apiKeys.readSub' => 'Ve todo, no cambia nada',
          'apiKeys.full' => 'Acceso completo',
          'apiKeys.fullSub' => 'Todo en este workspace',
          'apiKeys.custom' => 'Personalizada',
          'apiKeys.filterAccess' => 'Acceso',
          'apiKeys.filterConfig' => 'Config',
          'apiKeys.filterPermission' => 'Permiso',
          'apiKeys.unlimited' => 'Todas las configs',
          'apiKeys.newTitle' => 'Nueva API key',
          'apiKeys.editTitle' => ({required Object name}) => 'Editar ${name}',
          'apiKeys.name' => 'Nombre',
          'apiKeys.nameHint' => 'Qué la usa. El registro de ejecuciones lo muestra en las ejecuciones que lanza.',
          'apiKeys.access' => 'Acceso',
          'apiKeys.permissions' => ({
            required Object n,
            required Object total,
          }) => 'Permisos · ${n} de ${total}',
          'apiKeys.limit' => 'Solo algunas configs',
          'apiKeys.limitHint' => 'Ejecuta solo estas y ve solo sus ejecuciones, y no puede crear configs, usar el canvas ni cambiar orígenes o destinos. Apagado: todas las configs del workspace, también las nuevas.',
          'apiKeys.limitOff' => 'Solo para configs y ejecuciones: dale a la key un permiso sobre ellas para limitarla.',
          'apiKeys.notLimitable' =>
            'No con Solo algunas configs: llega más allá de ellas',
          'apiKeys.noConfigs' => 'Este workspace aún no tiene configs.',
          'apiKeys.renewNote' =>
            'La key no cambia. Para renovarla, crea otra y borra esta.',
          'apiKeys.summaryAll' => ({
            required Object n,
          }) => 'Todas las configs · ${n} permisos',
          'apiKeys.summarySome' =>
            ({required num configs, required Object n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  configs,
                  one: '${configs} config · ${n} permisos',
                  other: '${configs} configs · ${n} permisos',
                ),
          'apiKeys.save' => 'Guardar',
          'apiKeys.createButton' => 'Crear key',
          'apiKeys.readyTitle' => ({
            required Object name,
          }) => '${name} está lista',
          'apiKeys.readyWarning' => 'Cópiala ahora: no se vuelve a mostrar. Si la pierdes, bórrala y crea otra.',
          'apiKeys.copy' => 'Copiar',
          'apiKeys.copied' => 'Copiada',
          'apiKeys.use' => 'Úsala',
          'apiKeys.basicNote' => ({
            required Object id,
          }) => 'O con Basic auth: el usuario es ${id} y la contraseña el resto de la key. …/runs/RUN_ID/events sigue una ejecución hasta que termina.',
          'apiKeys.done' => 'Listo',
          'apiKeys.deleteTitle' => ({
            required Object name,
          }) => '¿Borrar la key ${name}?',
          'apiKeys.deleteConfirm' => 'Lo que la use recibe un 401 desde ahora. Las ejecuciones que lanzó se quedan en el registro. No se puede deshacer: para dar acceso de nuevo, crea otra key.',
          'apiKeys.deleted' => ({
            required Object name,
          }) => 'Key ${name} borrada',
          'apiKeys.saved' => ({required Object name}) => 'Key ${name} guardada',
          'apiKeys.group.workspace' => 'WORKSPACE',
          'apiKeys.group.sources' => 'ORÍGENES',
          'apiKeys.group.destinations' => 'DESTINOS',
          'apiKeys.group.configs' => 'CONFIGS',
          'apiKeys.group.runs' => 'EJECUCIONES',
          'apiKeys.group.canvas' => 'LIENZO',
          'apiKeys.group.activity' => 'ACTIVIDAD',
          'apiKeys.action.list' => 'Listar',
          'apiKeys.action.view' => 'Ver',
          'apiKeys.action.create' => 'Crear',
          'apiKeys.action.edit' => 'Editar',
          'apiKeys.action.delete' => 'Borrar',
          'apiKeys.action.test' => 'Probar',
          'apiKeys.action.run' => 'Ejecutar',
          'apiKeys.action.save' => 'Guardar',
          'apiKeys.action.download' => 'Descargar',
          'apiKeys.perm.workspaceGet' => 'Ver el nombre, la descripción y los valores por defecto del workspace',
          'apiKeys.perm.workspaceUpdate' => 'Cambiar el nombre, la descripción, el color y los valores por defecto del workspace',
          'apiKeys.perm.sourceList' => 'Listar los orígenes y su estado',
          'apiKeys.perm.sourceGet' =>
            'Ver un origen: su conexión, sin la contraseña',
          'apiKeys.perm.sourceCreate' => 'Agregar orígenes',
          'apiKeys.perm.sourceUpdate' =>
            'Cambiar un origen: su conexión y su contraseña',
          'apiKeys.perm.sourceDelete' =>
            'Borrar orígenes que ninguna config usa',
          'apiKeys.perm.sourceTest' => 'Probar la conexión de un origen',
          'apiKeys.perm.destinationList' =>
            'Listar los destinos y sus carpetas',
          'apiKeys.perm.destinationGet' =>
            'Ver un destino: su bucket, sin la clave secreta',
          'apiKeys.perm.destinationCreate' => 'Agregar destinos',
          'apiKeys.perm.destinationUpdate' =>
            'Cambiar un destino: su bucket, credenciales y carpetas',
          'apiKeys.perm.destinationDelete' =>
            'Borrar destinos que ninguna config usa',
          'apiKeys.perm.destinationTest' => 'Probar la conexión de un destino',
          'apiKeys.perm.configList' =>
            'Listar las configs, con su última y próxima ejecución',
          'apiKeys.perm.configGet' => 'Ver una config: programación, carpeta, nombre del archivo, compresión',
          'apiKeys.perm.configCreate' =>
            'Agregar configs entre un origen y un destino',
          'apiKeys.perm.configUpdate' => 'Cambiar una config: programación, carpeta, nombre del archivo, activa',
          'apiKeys.perm.configDelete' =>
            'Borrar configs (su historial de ejecuciones se queda)',
          'apiKeys.perm.configRun' => 'Lanzar un backup ahora, con una etiqueta opcional; espera su turno si la config ya se ejecuta',
          'apiKeys.perm.runList' => 'Listar las ejecuciones del registro',
          'apiKeys.perm.runGet' =>
            'Ver una ejecución, su log, y seguirla hasta que termine',
          'apiKeys.perm.runDownload' => 'Descargar el archivo de un backup: contiene todos los datos de su base de datos',
          'apiKeys.perm.canvasGet' =>
            'Leer el lienzo completo: nodos, configs y dónde están',
          'apiKeys.perm.canvasSave' => 'Guardar el lienzo completo: puede agregar, cambiar y borrar orígenes, destinos y configs',
          'apiKeys.perm.eventList' => 'Ver la actividad: los cambios, las pruebas de conexión y las retenciones (no las alertas ni las keys)',
          'alerts.title' => 'Alertas',
          'alerts.description' => 'Quién se entera cuando un backup falla.',
          'alerts.info' => 'Cada ejecución fallida de este workspace se envía a todas las alertas activas.',
          'alerts.create' => 'Nueva alerta',
          'alerts.search' => 'Buscar alertas',
          'alerts.columnName' => 'Nombre',
          'alerts.columnType' => 'Tipo',
          'alerts.columnSendsTo' => 'Envía a',
          'alerts.columnLastSend' => 'Último envío',
          'alerts.columnStatus' => 'Estado',
          'alerts.webhook' => 'Webhook',
          'alerts.email' => 'Correo',
          'alerts.webhookSub' =>
            'Un POST con un JSON a una URL: Slack, Discord, ntfy o la tuya',
          'alerts.emailSub' => 'Por tu servidor SMTP',
          'alerts.active' => 'Activa',
          'alerts.inactive' => 'Inactiva',
          'alerts.sent' => 'Enviada',
          'alerts.failed' => 'Falló',
          'alerts.nothingSent' => 'Nada enviado todavía',
          'alerts.justNow' => 'ahora mismo',
          'alerts.minutesAgo' => ({required Object n}) => 'hace ${n} min',
          'alerts.hoursAgo' => ({required Object n}) => 'hace ${n} h',
          'alerts.daysAgo' => ({required Object n}) => 'hace ${n} d',
          'alerts.sendTest' => 'Enviar prueba',
          'alerts.sendAgain' => 'Enviar de nuevo',
          'alerts.sending' => 'Enviando…',
          'alerts.enable' => 'Activar',
          'alerts.disable' => 'Desactivar',
          'alerts.enabled' => ({
            required Object name,
          }) => 'Alerta ${name} activada',
          'alerts.disabled' => ({
            required Object name,
          }) => 'Alerta ${name} desactivada',
          'alerts.created' => ({
            required Object name,
          }) => 'Alerta ${name} creada',
          'alerts.saved' => ({
            required Object name,
          }) => 'Alerta ${name} guardada',
          'alerts.deleted' => ({
            required Object name,
          }) => 'Alerta ${name} eliminada',
          'alerts.testSent' => ({
            required Object name,
          }) => 'Prueba enviada por ${name}',
          'alerts.testFailed' => ({
            required Object name,
            required Object error,
          }) => 'La prueba de ${name} falló: ${error}',
          'alerts.testFailedTitle' => 'No se pudo enviar',
          'alerts.testOk' => ({required Object host}) => '${host} la aceptó',
          'alerts.notTestedYet' => 'Todavía sin probar',
          'alerts.testIdle' =>
            'Envía un mensaje de prueba corto, en el idioma de la consola.',
          'alerts.testToContinue' =>
            'Envía una prueba que funcione para continuar',
          'alerts.notChanged' => 'Sin cambios: no hace falta probar',
          'alerts.emptyTitle' => 'Todavía no hay alertas',
          'alerts.emptyDescription' =>
            'Nadie se entera cuando un backup falla.',
          'alerts.deleteTitle' => ({
            required Object name,
          }) => '¿Eliminar la alerta ${name}?',
          'alerts.deleteConfirm' => 'Deja de avisar cuando un backup falla. Sus ajustes y su secreto guardados se borran de este workspace.',
          'alerts.filterType' => 'Tipo',
          'alerts.filterStatus' => 'Estado',
          'alerts.newTitle' => 'Nueva alerta',
          'alerts.editTitle' => 'Editar alerta',
          'alerts.formDescription' => 'Avisa a alguien cuando un backup falla.',
          'alerts.createButton' => 'Crear alerta',
          'alerts.stepType' => 'Nombre y tipo',
          'alerts.stepConnection' => 'Conexión',
          'alerts.stepMessage' => 'Mensaje y guardar',
          'alerts.name' => 'Nombre',
          'alerts.nameHint' => 'Slack de ops',
          'alerts.nameHelp' => 'Cómo aparece en la lista de alertas.',
          'alerts.typeTitle' => '¿Cómo se envía?',
          'alerts.webhookTitle' => '¿A dónde se envía?',
          'alerts.url' => 'URL',
          'alerts.urlHelp' => 'Es secreta: se guarda cifrada y no se vuelve a mostrar. La lista muestra solo su host.',
          'alerts.urlInvalid' => 'No es una URL (https://host/ruta)',
          'alerts.webhookNote' => 'Dumpling envía un POST con un JSON: el workspace, la ejecución y su error, y una frase que Slack y Discord muestran.',
          'alerts.savedKeep' => 'Guardada. Déjala vacía para mantenerla.',
          'alerts.emailTitle' => '¿Qué servidor lo envía?',
          'alerts.mailServices' => 'Servicios de correo comunes',
          'alerts.mailServicesNote' => 'Elige uno para rellenarlo. Gmail, Yahoo e iCloud piden una contraseña de aplicación, no la de la cuenta.',
          'alerts.credentialsTitle' => 'Credenciales de la cuenta',
          'alerts.senderTitle' => '¿De quién y para quién?',
          'alerts.host' => 'Host SMTP',
          'alerts.port' => 'Puerto',
          'alerts.portInvalid' => 'De 1 a 65535',
          'alerts.security' => 'Seguridad',
          'alerts.securityStarttls' => 'STARTTLS',
          'alerts.securityTls' => 'TLS',
          'alerts.securityNone' => 'Ninguna',
          'alerts.starttlsHelp' => 'Empieza en claro y pasa a TLS antes de enviar la contraseña. Normalmente el puerto 587.',
          'alerts.tlsHelp' =>
            'Cifrada desde el primer byte. Normalmente el puerto 465.',
          'alerts.noneWarning' => 'Sin cifrado la contraseña y el mensaje viajan en claro: solo para un servidor en una red de confianza.',
          'alerts.username' => 'Usuario',
          'alerts.password' => 'Contraseña',
          'alerts.passwordHelp' =>
            'Se guarda cifrada y no se vuelve a mostrar.',
          'alerts.from' => 'De',
          'alerts.fromName' => 'Nombre del remitente',
          'alerts.to' => 'Para',
          'alerts.toHelp' => 'Separa varias direcciones con comas.',
          'alerts.emailInvalid' => 'No es una dirección de correo',
          'alerts.messageTitle' => '¿Qué dice?',
          'alerts.subject' => 'Asunto',
          'alerts.message' => 'Mensaje',
          'alerts.messageHelp' => 'Opcional: vacío envía el texto por defecto. Lo que va entre llaves se reemplaza con los datos de la ejecución.',
          'alerts.messageHelpEmail' => 'Opcional: vacío envía el texto por defecto. Lo que va entre llaves se reemplaza con los datos de la ejecución, en el asunto y en el mensaje.',
          'alerts.preview' => 'Vista previa',
          'alerts.exampleError' => 'Could not connect: connection refused',
          'alerts.placeholdersIntro' => 'Cada placeholder se reemplaza con los datos de la ejecución que falló.',
          'alerts.placeholderHelp.workspace' => 'Slug del workspace',
          'alerts.placeholderHelp.config' => 'Nombre del config que falló',
          'alerts.placeholderHelp.source' => 'Nombre de su origen',
          'alerts.placeholderHelp.destination' => 'Nombre de su destino',
          'alerts.placeholderHelp.error' => 'Por qué falló la ejecución',
          'alerts.placeholderHelp.runId' => 'Id de la ejecución',
          'alerts.placeholderHelp.startedAt' =>
            'Cuándo empezó la ejecución, en UTC (2026-12-04T03:00:00.000Z)',
          'alerts.placeholderHelp.duration' =>
            'Cuánto duró la ejecución, en segundos (12 s)',
          'activity.title' => 'Actividad',
          'activity.description' => 'Qué cambió en este workspace y quién lo cambió, cada prueba de conexión y cada alerta enviada. Horas en UTC, tu hora local debajo.',
          'activity.search' => 'Buscar por qué, objeto o quién',
          'activity.newTag' => 'Nuevo',
          'activity.view' => 'Ver',
          'activity.kept' => 'La actividad se conserva 90 días.',
          'activity.newestOnly' =>
            'Solo se muestran los 200 eventos más recientes.',
          'activity.emptyTitle' => 'Todavía no pasó nada',
          'activity.emptyDescription' => 'Los cambios, las pruebas de conexión y las alertas aparecen aquí a medida que pasan.',
          'activity.copyId' => 'Copiar el id de este evento',
          'activity.changes' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} cambio',
                  other: '${n} cambios',
                ),
          'activity.failures' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} fallo',
                  other: '${n} fallos',
                ),
          'activity.kind' => 'Tipo',
          'activity.who' => 'Quién',
          'activity.object' => 'Objeto',
          'activity.kindChange' => 'Cambio',
          'activity.kindCheck' => 'Prueba de conexión',
          'activity.kindAlert' => 'Alerta',
          'activity.kindRetention' => 'Retención',
          'activity.kindChanges' => 'Cambios',
          'activity.kindChecks' => 'Pruebas de conexión',
          'activity.kindAlerts' => 'Alertas',
          'activity.admin' => 'Admin',
          'activity.api' => 'API',
          'activity.apiKeys' => 'API keys',
          'activity.dumpling' => 'Dumpling',
          'activity.pipelineEditor' => 'Editor del pipeline',
          'activity.beforeRun' => ({
            required Object name,
          }) => 'Antes de la ejecución de ${name}',
          'activity.afterFailedRun' => ({
            required Object name,
          }) => 'Tras la ejecución fallida de ${name}',
          'activity.afterRun' => ({
            required Object name,
          }) => 'Tras la ejecución de ${name}',
          'activity.sources' => 'Orígenes',
          'activity.destinations' => 'Destinos',
          'activity.configs' => 'Configs',
          'activity.alerts' => 'Alertas',
          'activity.workspace' => 'Workspace',
          'activity.source' => 'Origen',
          'activity.destination' => 'Destino',
          'activity.config' => 'Config',
          'activity.alert' => 'Alerta',
          'activity.apiKey' => 'API key',
          'activity.sourceCreated' => 'Origen creado',
          'activity.sourceUpdated' => 'Origen actualizado',
          'activity.sourceDeleted' => 'Origen eliminado',
          'activity.destinationCreated' => 'Destino creado',
          'activity.destinationUpdated' => 'Destino actualizado',
          'activity.destinationDeleted' => 'Destino eliminado',
          'activity.configCreated' => 'Config creada',
          'activity.configUpdated' => 'Config actualizada',
          'activity.configDeleted' => 'Config eliminada',
          'activity.alertCreated' => 'Alerta creada',
          'activity.alertUpdated' => 'Alerta actualizada',
          'activity.alertDeleted' => 'Alerta eliminada',
          'activity.apiKeyCreated' => 'API key creada',
          'activity.apiKeyUpdated' => 'API key actualizada',
          'activity.apiKeyDeleted' => 'API key eliminada',
          'activity.alertEnabled' => 'Alerta activada',
          'activity.alertDisabled' => 'Alerta desactivada',
          'activity.activeToInactive' => 'Activa → inactiva',
          'activity.inactiveToActive' => 'Inactiva → activa',
          'activity.workspaceUpdated' => 'Workspace actualizado',
          'activity.workspaceImported' => 'Workspace importado',
          'activity.imported' => ({
            required Object sources,
            required Object destinations,
            required Object configs,
            required Object runs,
          }) => '${sources} orígenes · ${destinations} destinos · ${configs} configs · ${runs} ejecuciones',
          'activity.configDeletedSub' =>
            'Sus ejecuciones quedan en el registro',
          'activity.testPassed' => 'Prueba de conexión correcta',
          'activity.testFailed' => 'Prueba de conexión fallida',
          'activity.checkPassed' => 'Prueba de conexión correcta',
          'activity.checkFailed' => 'Prueba de conexión fallida',
          'activity.alertSent' => 'Alerta enviada',
          'activity.alertNotSent' => 'Alerta no enviada',
          'activity.alertTest' => 'Mensaje de prueba',
          'activity.retentionDeleted' => 'Backups eliminados por la retención',
          'activity.keepLast' => ({
            required Object n,
          }) => 'conservar los últimos ${n}',
          'activity.keepDays' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: 'conservar ${n} día',
                  other: 'conservar ${n} días',
                ),
          'activity.backups' =>
            ({required num n}) =>
                (_root.$meta.cardinalResolver ??
                PluralResolvers.cardinal('es'))(
                  n,
                  one: '${n} backup',
                  other: '${n} backups',
                ),
          'activity.when' => 'Cuándo',
          'activity.duration' => 'Duración',
          'activity.sentTo' => 'Enviada a',
          'activity.retention' => 'Retención',
          'activity.whatChanged' => 'Qué cambió',
          'activity.field' => 'Campo',
          'activity.before' => 'Antes',
          'activity.after' => 'Después',
          'activity.hidden' => 'Oculto',
          'activity.changed' => 'Cambiado',
          'activity.deletedValue' => 'Eliminado',
          'activity.secretsNote' =>
            'Los secretos nunca se muestran: solo que cambiaron.',
          'activity.keyNote' => 'La key en sí nunca se guarda ni se muestra.',
          'activity.configDeletedNote' => 'Sus ejecuciones quedan en el registro; sus backups, en el destino.',
          'activity.retentionNote' =>
            'Un backup eliminado no se puede recuperar.',
          'activity.viaEditor' => 'Guardado desde el editor del pipeline.',
          'activity.connected' => 'Conectado',
          'activity.couldNotConnect' => 'No se pudo conectar',
          'activity.sent' => 'Enviada',
          'activity.notSent' => 'No enviada',
          'activity.previousCheck' => 'Prueba anterior',
          'activity.checkRule' => 'Una ejecución registra su prueba solo cuando cambia el resultado; cada prueba manual se registra.',
          'activity.openSource' => 'Abrir origen',
          'activity.openDestination' => 'Abrir destino',
          'activity.openEditor' => 'Abrir en el editor del pipeline',
          'activity.openAlerts' => 'Editar alerta',
          'activity.openApiKeys' => 'Abrir API keys',
          'activity.viewRun' => 'Ver ejecución',
          'activity.shownOf' => ({
            required Object shown,
            required Object total,
          }) => '${shown} de ${total} eventos',
          'activity.fields.name' => 'Nombre',
          'activity.fields.type' => 'Tipo',
          'activity.fields.description' => 'Descripción',
          'activity.fields.color' => 'Color',
          'activity.fields.enabled' => 'Activa',
          'activity.fields.host' => 'Host',
          'activity.fields.port' => 'Puerto',
          'activity.fields.database' => 'Base de datos',
          'activity.fields.username' => 'Usuario',
          'activity.fields.password' => 'Contraseña',
          'activity.fields.sslMode' => 'SSL',
          'activity.fields.dumpFormat' => 'Formato del dump',
          'activity.fields.endpoint' => 'Endpoint',
          'activity.fields.bucket' => 'Bucket',
          'activity.fields.region' => 'Región',
          'activity.fields.accessKeyId' => 'Access key ID',
          'activity.fields.secretAccessKey' => 'Secret access key',
          'activity.fields.pathStyle' => 'URLs path-style',
          'activity.fields.folders' => 'Carpetas',
          'activity.fields.source' => 'Origen',
          'activity.fields.destination' => 'Destino',
          'activity.fields.folder' => 'Carpeta',
          'activity.fields.schedule' => 'Programación',
          'activity.fields.compression' => 'Compresión',
          'activity.fields.objectKey' => 'Object key',
          _ => null,
        } ??
        switch (path) {
          'activity.fields.keepLast' => 'Conservar los últimos',
          'activity.fields.keepDays' => 'Conservar durante (días)',
          'activity.fields.permissions' => 'Permisos',
          'activity.fields.configs' => 'Configs',
          'activity.fields.url' => 'URL',
          'activity.fields.to' => 'Para',
          'activity.fields.subject' => 'Asunto',
          'activity.fields.message' => 'Mensaje',
          'activity.fields.from' => 'De',
          _ => null,
        };
  }
}
