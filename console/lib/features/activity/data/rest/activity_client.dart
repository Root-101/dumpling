import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:dio/dio.dart';

class ActivityClient extends BaseClient {
  ActivityClient(super.dio);

  String _eventsUrl(String workspace) =>
      '$baseUrl/workspaces/$workspace/events';

  /// The newest events of [workspace] (200 at most, or [limit]); with
  /// [subject] and [kind], only those
  Future<List<Map<String, dynamic>>> list({
    required String workspace,
    String? kind,
    String? subject,
    int? limit,
    String? token,
  }) async {
    Response rawResponse = await dio.get(
      _eventsUrl(workspace),
      queryParameters: {'kind': ?kind, 'subject': ?subject, 'limit': ?limit},
      options: options(token: token),
    );
    return (rawResponse.data as List).cast<Map<String, dynamic>>();
  }

  /// Every event of [workspace] as it is recorded, while someone listens. A
  /// stream that says nothing for [silence] is broken: a [TimeoutException]
  Stream<SseEvent> events({
    required String workspace,
    String? token,
    Duration silence = const Duration(seconds: 45),
  }) => parseSse(
    BrowserWindow.streamText(
      '${_eventsUrl(workspace)}/stream',
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'Accept': 'text/event-stream',
      },
    ).timeout(silence),
  );
}
