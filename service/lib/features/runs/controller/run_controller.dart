import 'package:service/dumpling.dart';

class RunController {
  final RunService runService;

  RunController() : runService = di.find();

  /// `?source_type=postgres&destination_type=s3&status=failed&config=cfg_…`,
  /// `trigger=api`, `label=v1.4.2` and `limit` (1 to 200, the default), e.g.
  /// the last runs of one config
  Future<ResponseEntity> list(RequestEntity request) async {
    final runs = await runService.list(
      request.pathParam<String>('workspace'),
      sourceType: request.queryParam('source_type', values: SourceType.values),
      destinationType: request.queryParam(
        'destination_type',
        values: DestinationType.values,
      ),
      status: request.queryParam('status', values: RunStatus.values),
      trigger: request.queryParam('trigger', values: RunTrigger.values),
      label: request.queryParam<String>('label'),
      configId: request.queryParam<String>('config'),
      only: ApiKeyPrincipal.configsOf(request),
      limit: request.queryParam<int>('limit') ?? RunService.maxRuns,
    );
    return ResponseEntity.ok(body: runs);
  }

  Future<ResponseEntity> get(RequestEntity request) async {
    final run = await runService.get(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('run'),
      only: ApiKeyPrincipal.configsOf(request),
    );
    return ResponseEntity.ok(body: run);
  }

  /// A link to download the backup of the run (see [RunService.downloadLink]).
  Future<ResponseEntity> downloadLink(RequestEntity request) async {
    final link = await runService.downloadLink(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('run'),
      only: ApiKeyPrincipal.configsOf(request),
      key: ApiKeyPrincipal.of(request),
    );
    return ResponseEntity(201, body: link);
  }

  /// The file of a download link, as it comes from the destination. No
  /// token: the ticket of the link is the credential, good once.
  Future<ResponseEntity> download(RequestEntity request) async {
    final file = await runService.download(request.pathParam<String>('ticket'));
    // of a key Dumpling validated, but it goes into a header
    final name = file.name.replaceAll(RegExp(r'[^\w.\-]'), '_');
    return ResponseEntity(
      200,
      body: file.data,
      headers: {
        HttpHeader.contentType: 'application/octet-stream',
        HttpHeader.contentDisposition: 'attachment; filename="$name"',
        HttpHeader.contentLength: ?file.length?.toString(),
        HttpHeader.cacheControl: 'no-store',
      },
    );
  }

  /// 202: the run goes on in the background (or waits its turn, queued); its
  /// id is in the answer. The body is optional: `{"label": "v1.4.2"}`.
  Future<ResponseEntity> runNow(RequestEntity request) async {
    final body = await request.body<RunNowRequest?>();
    final run = await runService.runNow(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('config'),
      label: body?.label,
      key: ApiKeyPrincipal.of(request),
    );
    return ResponseEntity(202, body: run);
  }

  /// Server-Sent Events of a run until it ends (see [RunService.events]).
  Future<ResponseEntity> events(RequestEntity request) async {
    final events = await runService.events(
      request.pathParam<String>('workspace'),
      request.pathParam<String>('run'),
      only: ApiKeyPrincipal.configsOf(request),
    );
    return ResponseEntity.sse(events);
  }

  /// Server-Sent Events of every run of the workspace, while the client
  /// listens (see [RunService.workspaceEvents]).
  Future<ResponseEntity> workspaceEvents(RequestEntity request) async {
    final events = await runService.workspaceEvents(
      request.pathParam<String>('workspace'),
      only: ApiKeyPrincipal.configsOf(request),
    );
    return ResponseEntity.sse(events);
  }
}
