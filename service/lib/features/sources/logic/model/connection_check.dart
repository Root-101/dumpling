import 'package:service/dumpling.dart';

/// The most of a text from a server (an error, a version) that is kept: it
/// goes into the check, the run and the log, on every run, and a server can
/// make it as long as it likes.
const int maxServerText = 2000;

/// [text] cut to [maxServerText] characters.
String clipText(String text) => text.length <= maxServerText
    ? text
    : '${text.substring(0, maxServerText)}…';

/// What a connection test found. The console writes the text in its language
/// from these fields; [message] is the raw error of the server or the network.
enum CheckStatus {
  /// Connected, and the dump tool can back it up
  connected,

  /// Connected, but the server is newer than the dump tool
  incompatible,

  /// Connected, but the dump tool is not installed where the service runs
  toolMissing,

  /// Could not connect or sign in
  failed,
}

/// Whether a destination may do something, as its last test or run found.
/// [unknown]: not checked yet (to read, a backup must exist), or the check
/// itself failed.
enum CheckPermission { allowed, denied, unknown }

class ConnectionCheck {
  final CheckStatus status;

  /// The version the server reports (`16.4`), when it answered.
  final String? serverVersion;

  /// The version of the dump tool (`pg_dump 18.0`), when it is installed.
  final String? toolVersion;

  final String? message;
  final int durationMs;
  final DateTime checkedAt;

  /// Of a destination that connected (it can write): whether it can also
  /// delete, which the retention needs, and read, which a download needs.
  final CheckPermission? canDelete;
  final CheckPermission? canRead;

  ConnectionCheck({
    required this.status,
    String? serverVersion,
    this.toolVersion,
    String? message,
    required this.durationMs,
    required this.checkedAt,
    this.canDelete,
    this.canRead,
  }) : serverVersion = serverVersion == null ? null : clipText(serverVersion),
       message = message == null ? null : clipText(message);

  factory ConnectionCheck.fromJson(Map<String, dynamic> json) =>
      ConnectionCheck(
        status: CheckStatus.values.byName(json['status'] as String),
        serverVersion: json['server_version'] as String?,
        toolVersion: json['tool_version'] as String?,
        message: json['message'] as String?,
        durationMs: json['duration_ms'] as int,
        checkedAt: DateTime.parse(json['checked_at'] as String),
        canDelete: _permission(json, 'delete'),
        canRead: _permission(json, 'read'),
      );

  /// Null in the checks of before 0.4.0 and in those of a source.
  static CheckPermission? _permission(Map<String, dynamic> json, String name) {
    final value = (json['permissions'] as Map<String, dynamic>?)?[name];
    return value == null
        ? null
        : CheckPermission.values.byName(value as String);
  }

  /// This check with what a run found about a permission.
  ConnectionCheck withPermissions({
    CheckPermission? canDelete,
    CheckPermission? canRead,
  }) => ConnectionCheck(
    status: status,
    serverVersion: serverVersion,
    toolVersion: toolVersion,
    message: message,
    durationMs: durationMs,
    checkedAt: checkedAt,
    canDelete: canDelete ?? this.canDelete ?? CheckPermission.unknown,
    canRead: canRead ?? this.canRead ?? CheckPermission.unknown,
  );

  Map<String, Object?> toJson() => {
    'status': status.name,
    'server_version': serverVersion,
    'tool_version': toolVersion,
    'message': message,
    'duration_ms': durationMs,
    'checked_at': checkedAt.toJsonDate(),
    'permissions': canDelete == null && canRead == null
        ? null
        : {
            'write': CheckPermission.allowed.name,
            'delete': (canDelete ?? CheckPermission.unknown).name,
            'read': (canRead ?? CheckPermission.unknown).name,
          },
  };
}
