import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// How an event reads: its title, what it says in a line, who did it, its
/// icon and color, and the names of its fields. The service only stores
/// data: the text is written here, in the language of the console
abstract final class EventLook {
  static String subjectLabel(String type) {
    final t = app.intl.activity;
    return switch (type) {
      SubjectTypes.source => t.source,
      SubjectTypes.destination => t.destination,
      SubjectTypes.config => t.config,
      SubjectTypes.alert => t.alert,
      SubjectTypes.apiKey => t.apiKey,
      _ => t.workspace,
    };
  }

  static String kindLabel(String kind) {
    final t = app.intl.activity;
    return switch (kind) {
      EventKinds.check => t.kindCheck,
      EventKinds.alert => t.kindAlert,
      EventKinds.retention => t.kindRetention,
      _ => t.kindChange,
    };
  }

  static String title(ActivityEvent e) {
    final t = app.intl.activity;
    final byRun = e.actorKind == ActorKinds.system;
    final ok = !e.failed;
    return switch (e.type) {
      'source.created' => t.sourceCreated,
      'source.updated' => t.sourceUpdated,
      'source.deleted' => t.sourceDeleted,
      'destination.created' => t.destinationCreated,
      'destination.updated' => t.destinationUpdated,
      'destination.deleted' => t.destinationDeleted,
      'config.created' => t.configCreated,
      'config.updated' => t.configUpdated,
      'config.deleted' => t.configDeleted,
      'alert.created' => t.alertCreated,
      'alert.updated' => t.alertUpdated,
      'alert.deleted' => t.alertDeleted,
      'alert.enabled' => t.alertEnabled,
      'alert.disabled' => t.alertDisabled,
      'apikey.created' => t.apiKeyCreated,
      'apikey.updated' => t.apiKeyUpdated,
      'apikey.deleted' => t.apiKeyDeleted,
      'workspace.updated' => t.workspaceUpdated,
      'workspace.imported' => t.workspaceImported,
      'alert.sent' => ok ? t.alertSent : t.alertNotSent,
      'retention.deleted' => t.retentionDeleted,
      _ when e.kind == EventKinds.check =>
        byRun
            ? (ok ? t.checkPassed : t.checkFailed)
            : (ok ? t.testPassed : t.testFailed),
      _ => e.type,
    };
  }

  /// The line under the title
  static String detail(ActivityEvent e) {
    final t = app.intl.activity;
    switch (e.kind) {
      case EventKinds.check:
        final check = e.check;
        if (check == null) return '';
        if (check.status != CheckStatus.connected) {
          return check.message ?? ConnectionStatusLabel.labelOf(check);
        }
        return [
          ?check.serverVersion,
          ?check.toolVersion,
          if (e.checkDurationMs case final ms?) '$ms ms',
        ].join(' · ');
      case EventKinds.alert:
        final send = (e.data['send'] as Map?) ?? const {};
        final run = e.data['run'] as Map?;
        return [
          if (send['message'] case final String message) message,
          run == null ? t.alertTest : '${run['config_name']}',
          ?_to(e),
        ].join(' · ');
      case EventKinds.retention:
        final n = (e.data['backups'] as List?)?.length ?? 0;
        return [t.backups(n: n), ?retentionRule(e)].join(' · ');
    }
    return switch (e.type) {
      'alert.enabled' => t.inactiveToActive,
      'alert.disabled' => t.activeToInactive,
      'config.deleted' => t.configDeletedSub,
      'workspace.imported' => t.imported(
        sources: e.data['sources'] ?? 0,
        destinations: e.data['destinations'] ?? 0,
        configs: e.data['configs'] ?? 0,
        runs: e.data['runs'] ?? 0,
      ),
      _ when e.action == 'created' => _created(e),
      _ when e.action == 'deleted' => '',
      _ => {for (final c in e.changes) fieldLabel(c.field)}.join(', '),
    };
  }

  /// A new source or destination: its type and where it connects
  static String _created(ActivityEvent e) {
    final after = {for (final c in e.changes) c.field: c.after};
    final type = after['type'];
    final host = after['settings.host'] ?? after['settings.endpoint'];
    final port = after['settings.port'];
    return [
      if (type is String)
        switch (e.subjectType) {
          SubjectTypes.source => SourceTypeLook.labelOf(type),
          SubjectTypes.destination => DestinationTypeLook.labelOf(type),
          _ => AlertTypeLook.labelOf(type),
        },
      if (host != null) port == null ? '$host' : '$host:$port',
    ].join(' · ');
  }

  /// Where an alert went: its recipients, or the host of its webhook
  static String? _to(ActivityEvent e) => switch (e.data['to']) {
    final List to => to.join(', '),
    final String to => to,
    _ => null,
  };

  static String? sentTo(ActivityEvent e) => _to(e);

  /// `keep the last 7 · keep 30 days`, or null without a rule
  static String? retentionRule(ActivityEvent e) {
    final t = app.intl.activity;
    final last = e.data['keep_last'], days = e.data['keep_days'];
    if (last == null && days == null) return null;
    return [
      if (last is int) t.keepLast(n: last),
      if (days is int) t.keepDays(n: days),
    ].join(' · ');
  }

  static String who(ActivityEvent e) {
    final t = app.intl.activity;
    return switch (e.actorKind) {
      ActorKinds.admin => t.admin,
      ActorKinds.key => t.api,
      _ => t.dumpling,
    };
  }

  /// Under [who]: the user or key, and where; for Dumpling, which run
  static String whoSub(ActivityEvent e) {
    final t = app.intl.activity;
    if (e.actorKind != ActorKinds.system) {
      return [
        e.actorName,
        if (e.data['via'] == 'canvas') t.pipelineEditor,
      ].join(' · ');
    }
    return switch (e.kind) {
      EventKinds.check => t.beforeRun(name: e.actorName),
      EventKinds.alert => t.afterFailedRun(name: e.actorName),
      _ => t.afterRun(name: e.actorName),
    };
  }

  static (SvgAsset, Color) iconOf(ActivityEvent e) {
    final icons = app.assets.icons;
    final colors = app.colors;
    final bad = colors.status.error;
    return switch (e.kind) {
      EventKinds.check =>
        e.failed
            ? (icons.actions.close, bad)
            : (icons.actions.check, colors.status.success),
      EventKinds.alert => (
        icons.navigation.alerts,
        e.failed ? bad : colors.status.info,
      ),
      EventKinds.retention => (icons.actions.delete, colors.brand.accent),
      _ => (
        switch (e.action) {
          'created' => icons.actions.add,
          'deleted' => icons.actions.delete,
          _ when e.subjectType == SubjectTypes.apiKey => icons.navigation.keys,
          _ => icons.actions.edit,
        },
        colors.status.running,
      ),
    };
  }

  /// What the search looks in
  static String searchText(ActivityEvent e) => [
    title(e),
    e.subjectName,
    detail(e),
    who(e),
    whoSub(e),
  ].join(' ').toLowerCase();

  /// The name of a field of a change (`settings.host` → Host); one this
  /// console doesn't know reads as it comes
  static String fieldLabel(String field) {
    final f = app.intl.activity.fields;
    return switch (field.split('.').last) {
      'name' => f.name,
      'type' => f.type,
      'description' => f.description,
      'color' => f.color,
      'enabled' => f.enabled,
      'host' => f.host,
      'port' => f.port,
      'database' => f.database,
      'username' => f.username,
      'password' => f.password,
      'ssl_mode' => f.sslMode,
      'dump_format' => f.dumpFormat,
      'endpoint' => f.endpoint,
      'bucket' => f.bucket,
      'region' => f.region,
      'access_key_id' => f.accessKeyId,
      'secret_access_key' => f.secretAccessKey,
      'path_style' => f.pathStyle,
      'folders' => f.folders,
      'source_id' => f.source,
      'destination_id' => f.destination,
      'folder' => f.folder,
      'schedule' => f.schedule,
      'compression' => f.compression,
      'object_key' => f.objectKey,
      'keep_last' => f.keepLast,
      'keep_days' => f.keepDays,
      'permissions' => f.permissions,
      'config_ids' => f.configs,
      'url' => f.url,
      'to' => f.to,
      'subject' => f.subject,
      'message' => f.message,
      'from' => f.from,
      _ => field,
    };
  }

  /// A value of a change as it reads: a list joined, none as —
  static String value(Object? value) => switch (value) {
    null => '—',
    final List list => list.isEmpty ? '—' : list.join(', '),
    _ => '$value',
  };
}
