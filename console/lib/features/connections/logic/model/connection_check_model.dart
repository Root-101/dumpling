import 'package:console/app_exporter.dart';

/// The result of a connection test. The console writes the text from these
/// fields; [message] is the raw error of the server or the network
class ConnectionCheckModel {
  final CheckStatus status;

  /// `16.4`, when the server answered
  final String? serverVersion;

  /// `pg_dump 18.0`, when it is installed
  final String? toolVersion;
  final String? message;
  final DateTime checkedAt;

  /// Of a destination that connected (it can write): whether it can also
  /// delete (retention) and read (downloads). Null for a source, and in a
  /// check of before they were tested
  final CheckPermission? canDelete;
  final CheckPermission? canRead;

  const ConnectionCheckModel({
    required this.status,
    required this.checkedAt,
    this.serverVersion,
    this.toolVersion,
    this.message,
    this.canDelete,
    this.canRead,
  });

  /// `16` of `16.4`
  String? get serverMajor => serverVersion?.split('.').first;
}
