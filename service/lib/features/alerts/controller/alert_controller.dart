import 'package:service/dumpling.dart';

class AlertController {
  final AlertService alertService;

  AlertController() : alertService = di.find();

  /// Every type, the disabled ones too (the console shows them as soon).
  Future<ResponseEntity> types(RequestEntity request) async {
    return ResponseEntity.ok(body: AlertType.values);
  }

  Future<ResponseEntity> list(RequestEntity request) async {
    final alerts = await alertService.list(
      request.pathParam<String>('workspace'),
    );
    return ResponseEntity.ok(body: alerts);
  }

  Future<ResponseEntity> reorder(RequestEntity request) async {
    final body = await request.body<OrderRequest>();

    final items = await alertService.reorder(
      request.pathParam<String>('workspace'),
      body,
    );
    return ResponseEntity.ok(body: items);
  }

  Future<ResponseEntity> get(RequestEntity request) async {
    final alert = await alertService.get(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('alert'),
    );
    return ResponseEntity.ok(body: alert);
  }

  Future<ResponseEntity> create(RequestEntity request) async {
    final body = await request.body<AlertRequest>();

    final alert = await alertService.create(
      request.pathParam<String>('workspace'),
      body,
      actor: Actor.of(request),
    );
    return created(request, alert.id, alert);
  }

  Future<ResponseEntity> update(RequestEntity request) async {
    final body = await request.body<AlertRequest>();

    final alert = await alertService.update(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('alert'),
      body,
      actor: Actor.of(request),
    );
    return ResponseEntity.ok(body: alert);
  }

  Future<ResponseEntity> setEnabled(RequestEntity request) async {
    final body = await request.body<AlertEnabledRequest>();

    final alert = await alertService.setEnabled(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('alert'),
      body.enabled!,
      actor: Actor.of(request),
    );
    return ResponseEntity.ok(body: alert);
  }

  Future<ResponseEntity> delete(RequestEntity request) async {
    await alertService.delete(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('alert'),
      actor: Actor.of(request),
    );
    return ResponseEntity.noContent();
  }

  /// The settings of the form, before saving; `?alert=` reuses the stored
  /// secrets of the alert being edited.
  Future<ResponseEntity> testUnsaved(RequestEntity request) async {
    final body = await request.body<AlertRequest>();

    final send = await alertService.testUnsaved(
      request.pathParam<String>('workspace'),
      body,
      alertId: request.queryParam<String>('alert'),
    );
    return ResponseEntity.ok(body: send);
  }

  Future<ResponseEntity> testSaved(RequestEntity request) async {
    final send = await alertService.testSaved(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('alert'),
      actor: Actor.of(request),
    );
    return ResponseEntity.ok(body: send);
  }
}
