import 'dart:convert';

import 'package:service/dumpling.dart';

/// The workspace itself as a source: its dump is its export ([TransferFile]),
/// so the canvas, the credentials (encrypted) and the runs reach a bucket
/// like any backup, and the current import restores it.
class DumplingSourceDriver implements SourceDriver {
  /// Nothing to connect to: always connected, as this Dumpling.
  @override
  Future<ConnectionCheck> testConnection(
    SourceSettings settings,
    Map<String, String> secrets,
  ) async => ConnectionCheck(
    status: CheckStatus.connected,
    serverVersion: dumplingVersion,
    durationMs: 0,
    checkedAt: utcNow(),
  );

  // The service is looked up here: it needs the canvas, which needs the
  // drivers.
  @override
  Stream<List<int>> dump(
    SourceSettings settings,
    Map<String, String> secrets,
    String workspace,
  ) async* {
    final file = await di.find<TransferService>().export(slug: workspace);
    // indented, as the console downloads it: a file to read by hand too
    yield utf8.encode(const JsonEncoder.withIndent('  ').convert(file));
  }

  @override
  String extension(SourceSettings settings) => '.json';

  @override
  String databaseName(SourceSettings settings, String workspace) => workspace;
}
