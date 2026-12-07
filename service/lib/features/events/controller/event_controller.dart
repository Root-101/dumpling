import 'package:service/dumpling.dart';

class EventController {
  final EventService eventService;

  EventController() : eventService = di.find();

  /// `?kind=change&actor=key&subject_type=source&subject=src_…` and
  /// `before=evt_…` (the last one of the page before) and `limit` (1 to 200,
  /// the default)
  Future<ResponseEntity> list(RequestEntity request) async {
    final events = await eventService.list(
      request.pathParam<String>('workspace'),
      kind: request.queryParam('kind', values: EventKind.values),
      actor: request.queryParam('actor', values: ActorKind.values),
      subjectType: request.queryParam(
        'subject_type',
        values: SubjectType.values,
      ),
      subjectId: request.queryParam<String>('subject'),
      before: request.queryParam<String>('before'),
      key: ApiKeyPrincipal.of(request),
      limit: request.queryParam<int>('limit') ?? EventService.maxEvents,
    );
    return ResponseEntity.ok(body: events);
  }

  /// Server-Sent Events of the workspace's activity, while the client
  /// listens (see [EventService.stream]).
  Future<ResponseEntity> stream(RequestEntity request) async {
    final events = await eventService.stream(
      request.pathParam<String>('workspace'),
      key: ApiKeyPrincipal.of(request),
    );
    return ResponseEntity.sse(events);
  }
}
