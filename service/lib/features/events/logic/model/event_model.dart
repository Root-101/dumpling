import 'dart:convert';

import 'package:service/dumpling.dart';

/// [change]: something was created, changed or deleted; [check]: a connection
/// test; [alert]: an alert was sent (or failed to); [retention]: backups a
/// retention deleted.
enum EventKind { change, check, alert, retention }

/// [system]: Dumpling itself, during a run (its id and config are the actor's).
enum ActorKind { admin, key, system }

enum SubjectType { workspace, source, destination, config, alert, apikey }

/// Who did what an event records.
class Actor {
  final ActorKind kind;

  /// The API key, or the run; null for the admin.
  final String? id;

  /// The admin's user, the key's name, or the config of the run.
  final String name;

  const Actor(this.kind, this.name, {this.id});

  /// The run [runId] of [config].
  const Actor.run(String runId, String config)
    : this(ActorKind.system, config, id: runId);

  /// Who made [request]: the admin or an API key.
  static Actor of(RequestEntity request) {
    final key = ApiKeyPrincipal.of(request);
    if (key != null) return Actor(ActorKind.key, key.name, id: key.id);
    return Actor(ActorKind.admin, AdminPrincipal.of(request)?.username ?? '');
  }
}

/// An event to record: what [EventService.record] stores.
class NewEvent {
  final String workspace;
  final EventKind kind;
  final String type;
  final Actor actor;
  final SubjectType subjectType;
  final String subjectId;
  final String subjectName;
  final Map<String, Object?> data;

  const NewEvent({
    required this.workspace,
    required this.kind,
    required this.type,
    required this.actor,
    required this.subjectType,
    required this.subjectId,
    required this.subjectName,
    this.data = const {},
  });

  /// [subject] created, updated or deleted: `<subject>.<what>`, with the fields
  /// that changed between [before] and [after] (see [Changes]). None for an
  /// update that changed nothing.
  static NewEvent? change(
    String workspace,
    Actor actor,
    SubjectType subject, {
    required String id,
    required String name,
    Map<String, Object?>? before,
    Map<String, Object?>? after,
    Iterable<String> secrets = const [],
    Map<String, Object?> data = const {},
  }) {
    final changes = Changes.between(before, after, secrets: secrets);
    final what = before == null
        ? 'created'
        : after == null
        ? 'deleted'
        : 'updated';
    if (what == 'updated' && changes.isEmpty) return null;
    return NewEvent(
      workspace: workspace,
      kind: EventKind.change,
      type: '${subject.name}.$what',
      actor: actor,
      subjectType: subject,
      subjectId: id,
      subjectName: name,
      data: {...data, 'changes': changes},
    );
  }

  /// A connection test of [subject] that found [check]; [previous] is the
  /// last check before it (JSON, as stored), to tell what changed.
  static NewEvent check(
    String workspace,
    Actor actor,
    SubjectType subject, {
    required String id,
    required String name,
    required ConnectionCheck check,
    required String? previous,
  }) => NewEvent(
    workspace: workspace,
    kind: EventKind.check,
    type: '${subject.name}.checked',
    actor: actor,
    subjectType: subject,
    subjectId: id,
    subjectName: name,
    data: {
      'check': check.toJson(),
      'previous': previous == null ? null : jsonDecode(previous),
    },
  );
}

/// The fields that differ between two snapshots of something (its model's
/// JSON): `{"field": "settings.host", "before": …, "after": …}`, nested maps
/// flattened with dots. A secret only says it changed: `{"field":
/// "settings.password", "secret": true}`.
abstract final class Changes {
  /// What changes by itself or isn't the thing's own: never a change.
  static const Set<String> _ignored = {
    'id',
    'workspace',
    'created_at',
    'updated_at',
    'last_check',
    'last_run',
    'next_run',
    'last_send',
    'last_used_at',
    'stats',
    // the text of a new API key: never stored
    'key',
  };

  static List<Map<String, Object?>> between(
    Map<String, Object?>? before,
    Map<String, Object?>? after, {
    Iterable<String> secrets = const [],
  }) {
    final a = _flat(before ?? const {}), b = _flat(after ?? const {});
    return [
      for (final field in {...a.keys, ...b.keys})
        if (jsonEncode(a[field]) != jsonEncode(b[field]))
          {'field': field, 'before': a[field], 'after': b[field]},
      for (final field in secrets) {'field': field, 'secret': true},
    ];
  }

  /// [json] as plain values (a model's `toJson` may hold other models).
  static Map<String, Object?> _flat(Map<String, Object?> json) {
    final out = <String, Object?>{};
    void add(String prefix, Map<String, dynamic> map) {
      for (final MapEntry(:key, :value) in map.entries) {
        if (prefix.isEmpty && _ignored.contains(key)) continue;
        if (value is Map<String, dynamic>) {
          add('$prefix$key.', value);
        } else if (value != null) {
          out['$prefix$key'] = value;
        }
      }
    }

    add('', jsonDecode(jsonEncode(json)) as Map<String, dynamic>);
    return out;
  }

  /// The secret keys that differ between the stored values and the new ones,
  /// as fields of the settings (`settings.password`).
  static List<String> secretsBetween(
    Map<String, String> stored,
    Map<String, String> values,
  ) => [
    for (final key in {...stored.keys, ...values.keys})
      if (stored[key] != values[key]) 'settings.$key',
  ];
}

class EventModel {
  final EventTableData row;

  const EventModel(this.row);

  Map<String, Object?> toJson() => {
    'id': row.id,
    'workspace': row.workspaceSlug,
    'kind': row.kind.name,
    'type': row.type,
    'actor': {
      'kind': row.actorKind.name,
      'id': row.actorId,
      'name': row.actorName,
    },
    'subject': {
      'type': row.subjectType.name,
      'id': row.subjectId,
      'name': row.subjectName,
    },
    'data': jsonDecode(row.data),
    'created_at': row.createdAt.toJsonDate(),
  };
}
