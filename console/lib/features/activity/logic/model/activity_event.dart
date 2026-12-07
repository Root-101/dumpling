import 'package:console/app_exporter.dart';

/// `change`, `check`, `alert` or `retention`
abstract final class EventKinds {
  static const String change = 'change';
  static const String check = 'check';
  static const String alert = 'alert';
  static const String retention = 'retention';

  /// The values a filter of the URL (`?kind=`) takes
  static const Set<String> filters = {change, check, alert, retention};
}

/// Who did it: `admin`, `key` or `system` (a run of Dumpling)
abstract final class ActorKinds {
  static const String admin = 'admin';
  static const String key = 'key';
  static const String system = 'system';

  /// The values a filter of the URL (`?by=`) takes
  static const Set<String> filters = {admin, key, system};
}

/// What it is about: `workspace`, `source`, `destination`, `config`,
/// `alert` or `apikey`
abstract final class SubjectTypes {
  static const String workspace = 'workspace';
  static const String source = 'source';
  static const String destination = 'destination';
  static const String config = 'config';
  static const String alert = 'alert';
  static const String apiKey = 'apikey';

  /// The values a filter of the URL (`?object=`) takes
  static const Set<String> filters = {
    workspace,
    source,
    destination,
    config,
    alert,
    apiKey,
  };
}

/// A field that changed: [before] and [after] as the service stores them
/// (null: it had none); a [secret] only says it changed
class EventChange {
  final String field;
  final Object? before;
  final Object? after;
  final bool secret;

  const EventChange({
    required this.field,
    this.before,
    this.after,
    this.secret = false,
  });

  factory EventChange.fromJson(Map<String, dynamic> json) => EventChange(
    field: json['field'],
    before: json['before'],
    after: json['after'],
    secret: json['secret'] == true,
  );
}

/// Something that happened in a workspace, as the service recorded it: the
/// console writes its text ([EventLook])
class ActivityEvent {
  final String id;
  final String kind;

  /// `source.updated`, `source.checked`, `alert.sent`…
  final String type;
  final String actorKind;

  /// The API key, or the run of a [ActorKinds.system] one
  final String? actorId;

  /// The admin's user, the key's name or the config of the run
  final String actorName;
  final String subjectType;
  final String subjectId;
  final String subjectName;
  final Map<String, dynamic> data;
  final DateTime createdAt;

  /// It came live after the list was loaded
  final bool isNew;

  const ActivityEvent({
    required this.id,
    required this.kind,
    required this.type,
    required this.actorKind,
    required this.actorName,
    required this.subjectType,
    required this.subjectId,
    required this.subjectName,
    required this.data,
    required this.createdAt,
    this.actorId,
    this.isNew = false,
  });

  factory ActivityEvent.fromJson(Map<String, dynamic> json) => ActivityEvent(
    id: json['id'],
    kind: json['kind'],
    type: json['type'],
    actorKind: json['actor']['kind'],
    actorId: json['actor']['id'],
    actorName: json['actor']['name'],
    subjectType: json['subject']['type'],
    subjectId: json['subject']['id'],
    subjectName: json['subject']['name'],
    data: (json['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    createdAt: DateTime.parse(json['created_at']),
  );

  ActivityEvent asNew() => ActivityEvent(
    id: id,
    kind: kind,
    type: type,
    actorKind: actorKind,
    actorId: actorId,
    actorName: actorName,
    subjectType: subjectType,
    subjectId: subjectId,
    subjectName: subjectName,
    data: data,
    createdAt: createdAt,
    isNew: true,
  );

  /// `updated` of `source.updated`
  String get action => type.split('.').last;

  List<EventChange> get changes => [
    for (final c in (data['changes'] as List?) ?? const [])
      EventChange.fromJson((c as Map).cast<String, dynamic>()),
  ];

  /// What a check found, and the one before it
  ConnectionCheckModel? get check => _check(data['check']);
  ConnectionCheckModel? get previousCheck => _check(data['previous']);
  int? get checkDurationMs => (data['check'] as Map?)?['duration_ms'];

  static ConnectionCheckModel? _check(Object? json) => json == null
      ? null
      : ConnectionCheckResponse.fromJson((json as Map).cast<String, dynamic>())
            .toModel();

  /// Of an [EventKinds.alert]: whether it went out
  bool get sent => (data['send'] as Map?)?['status'] == 'sent';

  /// Of a check or an alert: whether it went well
  bool get failed => switch (kind) {
    EventKinds.check => check?.status != CheckStatus.connected,
    EventKinds.alert => !sent,
    _ => false,
  };

  /// The run that did it, for a [ActorKinds.system] actor
  String? get runId => actorKind == ActorKinds.system ? actorId : null;
}
