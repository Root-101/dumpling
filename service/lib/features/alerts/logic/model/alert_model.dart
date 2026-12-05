import 'dart:convert';

import 'package:service/dumpling.dart';

class AlertModel {
  final String id;
  final String workspace;
  final String name;
  final AlertType type;

  /// Where it goes and what it says, without its secrets.
  final Map<String, Object?> settings;
  final bool enabled;

  /// The last test or failed run it sent since the service started.
  final AlertSend? lastSend;
  final DateTime createdAt;
  final DateTime updatedAt;

  AlertModel({
    required this.id,
    required this.workspace,
    required this.name,
    required this.type,
    required this.settings,
    required this.enabled,
    this.lastSend,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AlertModel.fromRow(AlertTableData row, {AlertSend? lastSend}) =>
      AlertModel(
        id: row.id,
        workspace: row.workspaceSlug,
        name: row.name,
        type: row.type,
        settings: jsonDecode(row.settings) as Map<String, Object?>,
        enabled: row.enabled,
        lastSend: lastSend,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'workspace': workspace,
    'name': name,
    'type': type.name,
    'settings': settings,
    'enabled': enabled,
    'last_send': lastSend,
    'created_at': createdAt.toJsonDate(),
    'updated_at': updatedAt.toJsonDate(),
  };
}
