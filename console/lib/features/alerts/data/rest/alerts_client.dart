import 'package:console/app_exporter.dart';
import 'package:dio/dio.dart';

class AlertsClient extends BaseClient {
  /// A test waits for the server it sends through: the service gives each
  /// answer 10 s
  static const Duration testTimeout = Duration(seconds: 90);

  AlertsClient(super.dio);

  String _alertsUrl(String workspace) =>
      '$baseUrl/workspaces/$workspace/alerts';

  Future<List<Map<String, dynamic>>> list({
    required String workspace,
    String? token,
  }) async {
    Response rawResponse = await dio.get(
      _alertsUrl(workspace),
      options: options(token: token),
    );
    return (rawResponse.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> create({
    required String workspace,
    required Map<String, dynamic> request,
    String? token,
  }) async {
    Response rawResponse = await dio.post(
      _alertsUrl(workspace),
      data: request,
      options: options(token: token),
    );
    return rawResponse.data;
  }

  Future<Map<String, dynamic>> update({
    required String workspace,
    required String id,
    required Map<String, dynamic> request,
    String? token,
  }) async {
    Response rawResponse = await dio.put(
      '${_alertsUrl(workspace)}/$id',
      data: request,
      options: options(token: token),
    );
    return rawResponse.data;
  }

  Future<Map<String, dynamic>> setEnabled({
    required String workspace,
    required String id,
    required bool enabled,
    String? token,
  }) async {
    Response rawResponse = await dio.put(
      '${_alertsUrl(workspace)}/$id/enabled',
      data: {'enabled': enabled},
      options: options(token: token),
    );
    return rawResponse.data;
  }

  /// Sends the test message with the form, before saving it; [alertId]
  /// (editing) fills in the saved secret when the form has none
  Future<Map<String, dynamic>> testUnsaved({
    required String workspace,
    required Map<String, dynamic> request,
    String? alertId,
    String? token,
  }) async {
    Response rawResponse = await dio.post(
      '${_alertsUrl(workspace)}/test',
      data: request,
      queryParameters: {'alert': ?alertId},
      options: options(token: token).copyWith(receiveTimeout: testTimeout),
    );
    return rawResponse.data;
  }

  /// Sends the test message with a saved alert; the service keeps it as its
  /// last send
  Future<Map<String, dynamic>> testSaved({
    required String workspace,
    required String id,
    String? token,
  }) async {
    Response rawResponse = await dio.post(
      '${_alertsUrl(workspace)}/$id/test',
      options: options(token: token).copyWith(receiveTimeout: testTimeout),
    );
    return rawResponse.data;
  }

  /// Saves the order of every alert of [workspace], as [ids] list them
  Future<void> reorder({
    required String workspace,
    required List<String> ids,
    String? token,
  }) async {
    await dio.put(
      '${_alertsUrl(workspace)}/order',
      data: {'ids': ids},
      options: options(token: token),
    );
  }

  Future<void> delete({
    required String workspace,
    required String id,
    String? token,
  }) async {
    await dio.delete(
      '${_alertsUrl(workspace)}/$id',
      options: options(token: token),
    );
  }
}
