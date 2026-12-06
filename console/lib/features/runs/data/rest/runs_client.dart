import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:dio/dio.dart';

class RunsClient extends BaseClient {
  RunsClient(super.dio);

  String _runsUrl(String workspace) => '$baseUrl/workspaces/$workspace/runs';

  /// The newest runs of [workspace] (200 at most, or [limit]), without their
  /// log; with [configId], only the ones of that config
  Future<List<Map<String, dynamic>>> list({
    required String workspace,
    String? configId,
    int? limit,
    String? token,
  }) async {
    Response rawResponse = await dio.get(
      _runsUrl(workspace),
      queryParameters: {'config': ?configId, 'limit': ?limit},
      options: options(token: token),
    );
    return (rawResponse.data as List).cast<Map<String, dynamic>>();
  }

  /// Starts [configId] again: the run, running or queued behind the one in
  /// progress
  Future<Map<String, dynamic>> runAgain({
    required String workspace,
    required String configId,
    String? token,
  }) async {
    Response rawResponse = await dio.post(
      '$baseUrl/workspaces/$workspace/configs/$configId/run',
      options: options(token: token),
    );
    return rawResponse.data;
  }

  /// Every run of [workspace] as it changes, while someone listens. A stream
  /// that says nothing for [silence] (the service writes every 15 s) is
  /// broken, or a proxy holds it back: a [TimeoutException]
  Stream<SseEvent> events({
    required String workspace,
    String? token,
    Duration silence = const Duration(seconds: 45),
  }) => parseSse(
    BrowserWindow.streamText(
      '${_runsUrl(workspace)}/events',
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'Accept': 'text/event-stream',
      },
    ).timeout(silence),
  );

  /// A link that downloads the backup of run [id], once and for a minute:
  /// its path, from the root of the service
  Future<String> downloadLink({
    required String workspace,
    required String id,
    String? token,
  }) async {
    Response rawResponse = await dio.post(
      '${_runsUrl(workspace)}/$id/download',
      options: options(token: token),
    );
    return '${Environment.serviceUrl}${rawResponse.data['url']}';
  }

  /// One run with its log
  Future<Map<String, dynamic>> get({
    required String workspace,
    required String id,
    String? token,
  }) async {
    Response rawResponse = await dio.get(
      '${_runsUrl(workspace)}/$id',
      options: options(token: token),
    );
    return rawResponse.data;
  }
}
