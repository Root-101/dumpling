import 'package:service/dumpling.dart';

class ConfigController {
  final ConfigService configService;

  ConfigController() : configService = di.find();

  Future<ResponseEntity> list(RequestEntity request) async {
    final configs = await configService.list(
      request.pathParam<String>('workspace'),
      only: ApiKeyPrincipal.configsOf(request),
    );
    return ResponseEntity.ok(body: configs);
  }

  Future<ResponseEntity> reorder(RequestEntity request) async {
    final body = await request.body<OrderRequest>();

    final items = await configService.reorder(
      request.pathParam<String>('workspace'),
      body,
    );
    return ResponseEntity.ok(body: items);
  }

  Future<ResponseEntity> get(RequestEntity request) async {
    final config = await configService.get(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('config'),
      only: ApiKeyPrincipal.configsOf(request),
    );
    return ResponseEntity.ok(body: config);
  }

  /// `?keep_last=7&keep_days=30`: how many backups the next run would delete
  /// with that retention, before it is saved.
  Future<ResponseEntity> retention(RequestEntity request) async {
    final deletes = await configService.nextDeletes(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('config'),
      keepLast: request.queryParam<int>('keep_last'),
      keepDays: request.queryParam<int>('keep_days'),
      only: ApiKeyPrincipal.configsOf(request),
    );
    return ResponseEntity.ok(body: {'deletes': deletes});
  }

  Future<ResponseEntity> create(RequestEntity request) async {
    final body = await request.body<ConfigRequest>();

    final config = await configService.create(
      request.pathParam<String>('workspace'),
      body,
      actor: Actor.of(request),
    );
    return created(request, config.id, config);
  }

  Future<ResponseEntity> update(RequestEntity request) async {
    final config = await configService.update(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('config'),
      await request.body<ConfigRequest>(),
      only: ApiKeyPrincipal.configsOf(request),
      actor: Actor.of(request),
    );
    return ResponseEntity.ok(body: config);
  }

  Future<ResponseEntity> delete(RequestEntity request) async {
    await configService.delete(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('config'),
      only: ApiKeyPrincipal.configsOf(request),
      actor: Actor.of(request),
    );
    return ResponseEntity.noContent();
  }
}
