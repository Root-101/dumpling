import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

class EventDialogNavigator {
  Future<void> open(ActivityEvent event, {required String workspace}) =>
      app.dialog.open(
        dialog: EventDialog(event: event, workspace: workspace),
      );
}

/// An event in a dialog: what happened, to what, when and who did it; what
/// changed (secrets only as changed), what a check or an alert found, and
/// links to what it is about
class EventDialog extends StatelessWidget {
  static final EventDialogNavigator navigator = EventDialogNavigator();

  final ActivityEvent event;
  final String workspace;

  const EventDialog({required this.event, required this.workspace, super.key});

  @override
  Widget build(BuildContext context) {
    final e = event;
    final t = app.intl.activity;
    final colors = app.colors;
    final changes = e.changes;
    final check = e.check;
    final previous = e.previousCheck;
    final note = app.styles.s.copyWith(color: colors.neutral.grey4);
    final (String, String?) third = switch (e.kind) {
      EventKinds.check => (
        t.duration,
        RunsScreen.durationOf(
          e.checkDurationMs == null
              ? null
              : Duration(milliseconds: e.checkDurationMs!),
        ),
      ),
      EventKinds.alert => (t.sentTo, EventLook.sentTo(e) ?? '—'),
      EventKinds.retention => (t.retention, EventLook.retentionRule(e) ?? '—'),
      _ => (EventLook.subjectLabel(e.subjectType), e.subjectId),
    };
    final rows = switch (e.kind) {
      EventKinds.retention => [
        for (final b in (e.data['backups'] as List?) ?? const [])
          _Change(
            field: '${b['location'] ?? b['run_id']}',
            before: app.storageFormatter.formatSize(b['size_bytes'] ?? 0),
            after: t.deletedValue,
            mono: true,
          ),
      ],
      EventKinds.change => [
        for (final c in changes)
          c.secret
              ? _Change(
                  field: EventLook.fieldLabel(c.field),
                  before: t.hidden,
                  after: t.changed,
                  secret: true,
                )
              : _Change(
                  field: EventLook.fieldLabel(c.field),
                  before: EventLook.value(c.before),
                  after: EventLook.value(c.after),
                ),
      ],
      _ => const <_Change>[],
    };
    final changesNote = switch (e.kind) {
      EventKinds.retention => t.retentionNote,
      _ when changes.any((c) => c.secret) => t.secretsNote,
      _ when e.subjectType == SubjectTypes.apiKey => t.keyNote,
      _ when e.type == 'config.deleted' => t.configDeletedNote,
      _ when e.data['via'] == 'canvas' => t.viaEditor,
      _ => null,
    };
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: AppDialogFrame(
        color: colors.primary.backgroundForm,
        child: SizedBox(
          width: 720,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(event: e),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (e.kind == EventKinds.check && check != null) ...[
                        _ResultBox(
                          ok: check.status == CheckStatus.connected,
                          title: check.status == CheckStatus.connected
                              ? t.connected
                              : ConnectionStatusLabel.labelOf(check),
                          text: EventLook.detail(e),
                        ),
                        20.gap(),
                      ],
                      if (e.kind == EventKinds.alert) ...[
                        _ResultBox(
                          ok: e.sent,
                          title: e.sent ? t.sent : t.notSent,
                          text:
                              (e.data['send'] as Map?)?['message'] ??
                              EventLook.sentTo(e) ??
                              '',
                        ),
                        20.gap(),
                      ],
                      _Meta(event: e, third: third),
                      if (rows.isNotEmpty) ...[
                        22.gap(),
                        _SectionTitle(t.whatChanged),
                        10.gap(),
                        _ChangesTable(rows: rows),
                      ],
                      if (changesNote != null) ...[
                        10.gap(),
                        Text(changesNote, style: note),
                      ],
                      if (e.kind == EventKinds.check) ...[
                        22.gap(),
                        _SectionTitle(t.previousCheck),
                        10.gap(),
                        _PreviousCheck(check: previous),
                        10.gap(),
                        Text(t.checkRule, style: note),
                      ],
                    ],
                  ),
                ),
              ),
              _Footer(event: e, workspace: workspace),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final ActivityEvent event;

  const _Header({required this.event});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    final (_, color) = EventLook.iconOf(event);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 24, 18),
      decoration: BoxDecoration(
        color: colors.surface.surface1,
        border: Border(
          bottom: BorderSide(
            color: colors.neutral.grey5.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      EventLook.kindLabel(event.kind),
                      style: app.styles.s.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              10.gap(),
              Flexible(
                child: AppCopyId(
                  id: event.id,
                  tooltip: app.intl.activity.copyId,
                ),
              ),
            ],
          ),
          4.gap(),
          Text(
            EventLook.title(event),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: app.styles.h3.copyWith(
              height: 28 / 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            event.subjectName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.mono.copyWith(
              fontSize: 13,
              color: colors.neutral.grey3,
            ),
          ),
        ],
      ),
    );
  }
}

/// What a check or an alert found: green when it went well, red otherwise
class _ResultBox extends StatelessWidget {
  final bool ok;
  final String title;
  final String text;

  const _ResultBox({required this.ok, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    final color = ok ? colors.status.success : colors.status.error;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: app.dimensions.border.borderRadius.s,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 18,
            child: Center(
              child:
                  (ok
                          ? app.assets.icons.actions.check
                          : app.assets.icons.actions.close)
                      .build(size: 14, color: color),
            ),
          ),
          10.gap(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: app.styles.m.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (text.isNotEmpty) ...[
                  2.gap(),
                  // selectable: to copy the error
                  SelectionArea(
                    child: Text(
                      text,
                      style: AppText.mono.copyWith(
                        fontSize: 12,
                        color: colors.text.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// When, who, and what it is about (or how long, where it went, the rule)
class _Meta extends StatelessWidget {
  final ActivityEvent event;
  final (String, String?) third;

  const _Meta({required this.event, required this.third});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.activity;
    final colors = app.colors;
    final value = app.styles.l.copyWith(color: colors.text.primary);
    final sub = app.styles.xs.copyWith(color: colors.neutral.grey4);
    Widget item(String label, Widget child) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: app.styles.s.copyWith(color: colors.neutral.grey4),
          ),
          2.gap(),
          child,
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        item(
          t.when,
          AppDateTime(
            time: event.createdAt,
            alignment: CrossAxisAlignment.start,
            style: value,
          ),
        ),
        item(
          t.who,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(EventLook.who(event), style: value),
              Text(EventLook.whoSub(event), style: sub),
            ],
          ),
        ),
        item(
          third.$1,
          Text(
            third.$2 ?? '—',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: event.kind == EventKinds.change
                ? AppText.mono.copyWith(
                    fontSize: 12,
                    color: colors.neutral.grey3,
                  )
                : value,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: app.styles.s.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
      color: app.colors.primary.primaryFaded,
    ),
  );
}

/// A row of What changed
class _Change {
  final String field;
  final String before;
  final String after;
  final bool secret;
  final bool mono;

  const _Change({
    required this.field,
    required this.before,
    required this.after,
    this.secret = false,
    this.mono = false,
  });
}

/// Field, before (struck through) and after
class _ChangesTable extends StatelessWidget {
  final List<_Change> rows;

  const _ChangesTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.activity;
    final colors = app.colors;
    final divider = BorderSide(
      color: colors.neutral.white.withValues(alpha: 0.06),
    );
    Widget row(List<Widget> cells, {bool header = false}) => Container(
      constraints: BoxConstraints(minHeight: header ? 36 : 40),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(border: Border(top: divider)),
      child: Row(
        spacing: 12,
        children: [
          Expanded(flex: 4, child: cells[0]),
          Expanded(flex: 4, child: cells[1]),
          Expanded(flex: 4, child: cells[2]),
        ],
      ),
    );
    final head = app.styles.s.copyWith(color: colors.neutral.grey3);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: app.dimensions.border.borderRadius.s,
        border: Border.all(color: colors.neutral.grey5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: colors.surface.surface1,
            child: Row(
              spacing: 12,
              children: [
                Expanded(flex: 4, child: Text(t.field, style: head)),
                Expanded(flex: 4, child: Text(t.before, style: head)),
                Expanded(flex: 4, child: Text(t.after, style: head)),
              ],
            ),
          ),
          for (final c in rows)
            row([
              Text(
                c.field,
                style: c.mono
                    ? AppText.mono.copyWith(fontSize: 12)
                    : app.styles.m.copyWith(fontWeight: FontWeight.w600),
              ),
              SelectionArea(
                child: Text(
                  c.before,
                  style: c.secret
                      ? app.styles.m.copyWith(color: colors.neutral.grey4)
                      : AppText.mono.copyWith(
                          fontSize: 12,
                          color: colors.neutral.grey3,
                          decoration: c.before == '—' || c.after == '—'
                              ? null
                              : TextDecoration.lineThrough,
                          decorationColor: colors.neutral.grey3,
                        ),
                ),
              ),
              SelectionArea(
                child: Text(
                  c.after,
                  style: c.secret
                      ? app.styles.m.copyWith(color: colors.brand.accent)
                      : AppText.mono.copyWith(
                          fontSize: 12,
                          color: colors.text.primary,
                        ),
                ),
              ),
            ]),
        ],
      ),
    );
  }
}

/// The check before this one, or that there was none
class _PreviousCheck extends StatelessWidget {
  final ConnectionCheckModel? check;

  const _PreviousCheck({required this.check});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    final check = this.check;
    final color = ConnectionStatusLabel.colorOf(check);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: app.dimensions.border.borderRadius.s,
        border: Border.all(color: colors.neutral.grey5),
      ),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Text(
            ConnectionStatusLabel.labelOf(check),
            style: app.styles.m.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Text(
              check == null
                  ? ''
                  : check.status == CheckStatus.connected
                  ? [?check.serverVersion, ?check.toolVersion].join(' · ')
                  : check.message ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: app.styles.m.copyWith(color: colors.neutral.grey3),
            ),
          ),
          if (check != null)
            Text(
              app.intl.time.utc(
                time: app.dateFormatter.time.format(check.checkedAt.toUtc()),
              ),
              style: app.styles.s.copyWith(color: colors.neutral.grey3),
            ),
        ],
      ),
    );
  }
}

/// Links to what it is about, and Close
class _Footer extends StatelessWidget {
  final ActivityEvent event;
  final String workspace;

  const _Footer({required this.event, required this.workspace});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.activity;
    final colors = app.colors;
    final e = event;
    final gone = e.action == 'deleted';
    void go(VoidCallback to) {
      Navigator.of(context).pop();
      to();
    }

    final links = <(String, VoidCallback)>[
      if (!gone)
        ...switch (e.subjectType) {
          SubjectTypes.source => [
            (
              t.openSource,
              () => SourcesScreen.navigator.open(
                workspace: workspace,
                id: e.subjectId,
              ),
            ),
          ],
          SubjectTypes.destination => [
            (
              t.openDestination,
              () => DestinationsScreen.navigator.open(
                workspace: workspace,
                id: e.subjectId,
              ),
            ),
          ],
          SubjectTypes.config => [
            (
              t.openEditor,
              () => CanvasScreen.navigator.go(workspace: workspace),
            ),
          ],
          SubjectTypes.alert => [
            (
              t.openAlerts,
              () => AlertsScreen.navigator.go(workspace: workspace),
            ),
          ],
          SubjectTypes.apiKey => [
            (
              t.openApiKeys,
              () => ApiKeysScreen.navigator.go(workspace: workspace),
            ),
          ],
          _ => const <(String, VoidCallback)>[],
        },
      if (e.runId case final run?)
        (
          t.viewRun,
          () => ActivityScreen.navigator.open(workspace: workspace, id: run),
        ),
    ];
    final link = app.styles.m.copyWith(
      color: colors.primary.primaryFaded,
      decoration: TextDecoration.underline,
      decorationColor: colors.primary.primaryFaded,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.neutral.grey5.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        spacing: 16,
        children: [
          for (final (label, to) in links)
            InkWell(
              onTap: () => go(to),
              child: Text(label, style: link),
            ),
          const Spacer(),
          AppButton(
            label: app.intl.common.close,
            type: AppButtonType.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
