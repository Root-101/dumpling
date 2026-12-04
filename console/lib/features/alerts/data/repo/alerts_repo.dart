import 'package:console/app_exporter.dart';

class AlertsRepo {
  final AlertsClient client;

  AlertsRepo({required this.client});

  Future<List<AlertModel>> list({
    required String workspace,
    String? token,
  }) async {
    try {
      final response = await client.list(workspace: workspace, token: token);
      return response.map(alertOf).toList();
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  /// Creates the alert, or changes [id]
  Future<AlertModel> save({
    required String workspace,
    required AlertFormModel draft,
    String? id,
    String? token,
  }) async {
    try {
      final response = id == null
          ? await client.create(
              workspace: workspace,
              request: draft.toRequest(),
              token: token,
            )
          : await client.update(
              workspace: workspace,
              id: id,
              request: draft.toRequest(),
              token: token,
            );
      return alertOf(response);
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  Future<AlertModel> setEnabled({
    required String workspace,
    required String id,
    required bool enabled,
    String? token,
  }) async {
    try {
      return alertOf(
        await client.setEnabled(
          workspace: workspace,
          id: id,
          enabled: enabled,
          token: token,
        ),
      );
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  /// The test of the form; [alertId]: the alert being edited
  Future<AlertSendModel> testUnsaved({
    required String workspace,
    required AlertFormModel draft,
    String? alertId,
    String? token,
  }) async {
    try {
      return sendOf(
        await client.testUnsaved(
          workspace: workspace,
          request: draft.toRequest(),
          alertId: alertId,
          token: token,
        ),
      );
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  Future<AlertSendModel> testSaved({
    required String workspace,
    required String id,
    String? token,
  }) async {
    try {
      return sendOf(
        await client.testSaved(workspace: workspace, id: id, token: token),
      );
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  Future<void> reorder({
    required String workspace,
    required List<String> ids,
    String? token,
  }) async {
    try {
      await client.reorder(workspace: workspace, ids: ids, token: token);
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  Future<void> delete({
    required String workspace,
    required String id,
    String? token,
  }) async {
    try {
      await client.delete(workspace: workspace, id: id, token: token);
    } catch (e) {
      throw ExceptionConverter.parse(e);
    }
  }

  static AlertModel alertOf(Map<String, dynamic> json) {
    final send = json['last_send'] as Map<String, dynamic>?;
    return AlertModel(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      settings: json['settings'],
      enabled: json['enabled'],
      lastSend: send == null ? null : sendOf(send),
    );
  }

  static AlertSendModel sendOf(Map<String, dynamic> json) => AlertSendModel(
    sent: json['status'] == 'sent',
    message: json['message'],
    sentAt: DateTime.parse(json['sent_at']),
  );
}
