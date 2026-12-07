import 'dart:convert';

import 'package:console/app_exporter.dart';

class ActivityRepo {
  final ActivityClient client;

  ActivityRepo({required this.client});

  Future<List<ActivityEvent>> list({
    required String workspace,
    String? kind,
    String? subject,
    int? limit,
    String? token,
  }) async {
    try {
      final response = await client.list(
        workspace: workspace,
        kind: kind,
        subject: subject,
        limit: limit,
        token: token,
      );
      return response.map(ActivityEvent.fromJson).toList();
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  /// Null for the greeting, then every event of [workspace] as it is
  /// recorded; its errors as they come ([SseStatusException], a timeout)
  Stream<ActivityEvent?> events({required String workspace, String? token}) =>
      client
          .events(workspace: workspace, token: token)
          .where((e) => e.event == 'hello' || e.event == 'event')
          .map(
            (e) => e.event == 'hello'
                ? null
                : ActivityEvent.fromJson(jsonDecode(e.data)),
          );
}
