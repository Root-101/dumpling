import 'dart:convert';

import 'package:console/app_exporter.dart';

class RunsRepo {
  final RunsClient client;

  RunsRepo({required this.client});

  Future<List<RunModel>> list({
    required String workspace,
    String? configId,
    int? limit,
    String? token,
  }) async {
    try {
      final response = await client.list(
        workspace: workspace,
        configId: configId,
        limit: limit,
        token: token,
      );
      return response.map(RunModel.fromJson).toList();
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  Future<RunModel> runAgain({
    required String workspace,
    required String configId,
    String? token,
  }) async {
    try {
      final response = await client.runAgain(
        workspace: workspace,
        configId: configId,
        token: token,
      );
      return RunModel.fromJson(response);
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  /// The greeting of the service and then every run of [workspace] as it
  /// changes; its errors as they come ([SseStatusException], a timeout)
  Stream<RunEvent> events({required String workspace, String? token}) => client
      .events(workspace: workspace, token: token)
      .where((e) => e.event == 'hello' || e.event == 'run')
      .map((e) => RunEvent.fromJson(jsonDecode(e.data)));

  Future<String> downloadLink({
    required String workspace,
    required String id,
    String? token,
  }) async {
    try {
      return await client.downloadLink(
        workspace: workspace,
        id: id,
        token: token,
      );
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  Future<RunModel> get({
    required String workspace,
    required String id,
    String? token,
  }) async {
    try {
      final response = await client.get(
        workspace: workspace,
        id: id,
        token: token,
      );
      return RunModel.fromJson(response);
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }
}
