import 'dart:convert';

import 'package:service/dumpling.dart';

/// The file of an export, and the body of an import: workspaces with their
/// canvas, their credentials as stored (encrypted, bound to the ids in the
/// file) and the runs of their last month. What moves workspaces to another
/// Dumpling.
abstract final class TransferFile {
  static const String format = 'dumpling';

  /// Of the file, not of Dumpling: it changes only when an import can't read
  /// what an older export wrote (a rename, a new required field, another
  /// structure of `settings`, an enum value renamed or removed), with its
  /// step in [upgrades] and its file in `test/features/transfer/exports/`.
  /// A new optional field is not one of those.
  static const int version = 1;

  /// By the version it reads: the JSON of that version as the next one writes
  /// it. A published step is never edited.
  static const Map<int, Map<String, dynamic> Function(Map<String, dynamic>)>
  upgrades = {};

  /// [json] as this version writes it: the steps from its version on, one
  /// after the other. What is not an export of an older version (another
  /// format, a newer one) comes back as it is, for the import to refuse.
  static Map<String, dynamic> upgrade(
    Map<String, dynamic> json, {
    int to = version,
    Map<int, Map<String, dynamic> Function(Map<String, dynamic>)> steps =
        upgrades,
  }) {
    final from = json['version'];
    if (json['format'] != format || from is! int || from < 1) return json;
    for (var v = from; v < to; v++) {
      json = {...steps[v]!(json), 'version': v + 1};
    }
    return json;
  }

  /// The runs it carries, newest back to this.
  static const Duration runsSince = Duration(days: 30);

  static Map<String, Object?> toJson(
    List<TransferWorkspace> workspaces, {
    required DateTime exportedAt,
  }) => {
    'format': format,
    'version': version,
    'exported_at': exportedAt.toJsonDate(),
    'workspaces': workspaces,
  };
}

/// One workspace of an export.
class TransferWorkspace {
  final WorkspaceModel workspace;
  final CanvasModel canvas;

  /// The encrypted secrets of each source, destination and alert, by its id.
  final Map<String, String> secrets;
  final List<RunTableData> runs;
  final List<AlertTableData> alerts;

  TransferWorkspace({
    required this.workspace,
    required this.canvas,
    required this.secrets,
    required this.runs,
    this.alerts = const [],
  });

  Map<String, Object?> toJson() {
    final nodes = canvas.toJson();
    return {
      'workspace': {
        'name': workspace.name,
        'description': workspace.description,
        'color': workspace.color,
        'defaults': workspace.defaults,
      },
      'canvas': {
        'sources': nodes['sources'],
        'destinations': nodes['destinations'],
        'configs': nodes['configs'],
      },
      'secrets': secrets,
      'runs': [for (final run in runs) RunModel(run, withLog: true)],
      // Not in the files of before 0.3.0: optional on import
      'alerts': [
        for (final alert in alerts)
          {
            'id': alert.id,
            'name': alert.name,
            'type': alert.type.name,
            'settings': jsonDecode(alert.settings),
            'enabled': alert.enabled,
          },
      ],
    };
  }
}
