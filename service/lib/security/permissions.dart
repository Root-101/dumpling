/// The permission of each endpoint, checked by its `AuthFilter`. The admin, the
/// only user for now, gets [all] in its token; users with fewer can come later.
abstract final class Permissions {
  static const String authSession = 'auth.session';

  static const String workspaceList = 'workspace.list';
  static const String workspaceGet = 'workspace.get';
  static const String workspaceCreate = 'workspace.create';
  static const String workspaceUpdate = 'workspace.update';
  static const String workspaceDelete = 'workspace.delete';
  static const String workspaceExport = 'workspace.export';
  static const String workspaceImport = 'workspace.import';

  static const String sourceList = 'source.list';
  static const String sourceGet = 'source.get';
  static const String sourceCreate = 'source.create';
  static const String sourceUpdate = 'source.update';
  static const String sourceDelete = 'source.delete';
  static const String sourceTest = 'source.test';

  static const String destinationList = 'destination.list';
  static const String destinationGet = 'destination.get';
  static const String destinationCreate = 'destination.create';
  static const String destinationUpdate = 'destination.update';
  static const String destinationDelete = 'destination.delete';
  static const String destinationTest = 'destination.test';

  static const String configList = 'config.list';
  static const String configGet = 'config.get';
  static const String configCreate = 'config.create';
  static const String configUpdate = 'config.update';
  static const String configDelete = 'config.delete';
  static const String configRun = 'config.run';

  static const String runList = 'run.list';
  static const String runGet = 'run.get';

  /// The file of a backup: all the data of its database.
  static const String runDownload = 'run.download';

  /// The Activity of a workspace (without its alerts and keys for an API key).
  static const String eventList = 'event.list';

  static const String canvasGet = 'canvas.get';
  static const String canvasSave = 'canvas.save';

  static const String apiKeyList = 'apikey.list';
  static const String apiKeyCreate = 'apikey.create';
  static const String apiKeyUpdate = 'apikey.update';
  static const String apiKeyDelete = 'apikey.delete';

  /// Only the admin: an alert sends what happens in a workspace wherever it
  /// says, so none of these is in [grantable].
  static const String alertList = 'alert.list';
  static const String alertGet = 'alert.get';
  static const String alertCreate = 'alert.create';
  static const String alertUpdate = 'alert.update';
  static const String alertDelete = 'alert.delete';
  static const String alertTest = 'alert.test';

  /// Every permission: add each new one here too.
  static const List<String> all = [
    authSession,
    workspaceList,
    workspaceGet,
    workspaceCreate,
    workspaceUpdate,
    workspaceDelete,
    workspaceExport,
    workspaceImport,
    sourceList,
    sourceGet,
    sourceCreate,
    sourceUpdate,
    sourceDelete,
    sourceTest,
    destinationList,
    destinationGet,
    destinationCreate,
    destinationUpdate,
    destinationDelete,
    destinationTest,
    configList,
    configGet,
    configCreate,
    configUpdate,
    configDelete,
    configRun,
    runList,
    runGet,
    runDownload,
    eventList,
    canvasGet,
    canvasSave,
    apiKeyList,
    apiKeyCreate,
    apiKeyUpdate,
    apiKeyDelete,
    alertList,
    alertGet,
    alertCreate,
    alertUpdate,
    alertDelete,
    alertTest,
  ];

  /// What an API key may be given: the routes of one workspace. Never the
  /// session, the other workspaces (list, create, delete, export, import), the
  /// alerts, nor the keys themselves, so a key can't make another.
  static const List<String> grantable = [
    workspaceGet,
    workspaceUpdate,
    sourceList,
    sourceGet,
    sourceCreate,
    sourceUpdate,
    sourceDelete,
    sourceTest,
    destinationList,
    destinationGet,
    destinationCreate,
    destinationUpdate,
    destinationDelete,
    destinationTest,
    configList,
    configGet,
    configCreate,
    configUpdate,
    configDelete,
    configRun,
    runList,
    runGet,
    runDownload,
    eventList,
    canvasGet,
    canvasSave,
  ];

  /// What a key limited to some configs sees only for them: without one of
  /// these, the limit changes nothing.
  static const List<String> limitable = [
    configList,
    configGet,
    configUpdate,
    configDelete,
    configRun,
    runList,
    runGet,
    runDownload,
  ];

  /// What a key limited to some configs can't have: the canvas reads and
  /// saves every config, a config it creates would be out of its reach, and
  /// a source or destination is shared with the configs it doesn't reach (a
  /// new one, or a test, makes the service connect where the key says), and
  /// the activity tells of every config.
  static const List<String> notLimitable = [
    sourceCreate,
    sourceUpdate,
    sourceDelete,
    sourceTest,
    destinationCreate,
    destinationUpdate,
    destinationDelete,
    destinationTest,
    configCreate,
    eventList,
    canvasGet,
    canvasSave,
  ];
}
