import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The connection checks of a detail: the newest ones of the Activity (each
/// test, and a run's check when its result changed), who ran each and when;
/// before the history loads, or without one, its last check
class ConnectionCheckPanel extends StatefulWidget {
  final ConnectionCheckModel? check;
  final bool testing;

  /// The source or destination, and its workspace: whose checks to show
  final String workspace;
  final String subjectId;

  /// Before the first test: what the test does
  final String idleSub;

  /// After a test that connected: what it found
  final String Function(ConnectionCheckModel check) connectedSub;

  const ConnectionCheckPanel({
    required this.check,
    required this.testing,
    required this.workspace,
    required this.subjectId,
    required this.idleSub,
    required this.connectedSub,
    super.key,
  });

  @override
  State<ConnectionCheckPanel> createState() => _ConnectionCheckPanelState();
}

class _ConnectionCheckPanelState extends State<ConnectionCheckPanel> {
  @override
  void initState() {
    super.initState();
    context.read<ActivityCubit>().loadChecks(
      widget.workspace,
      widget.subjectId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = app.intl.connections;
    final colors = app.colors;
    final history = context.select<ActivityCubit, List<ActivityEvent>?>(
      (c) => c.state.data.workspace == widget.workspace
          ? c.state.data.checks[widget.subjectId]
          : null,
    );
    String detailOf(ConnectionCheckModel? check) => check == null
        ? widget.idleSub
        : check.status == CheckStatus.connected
        ? widget.connectedSub(check)
        : check.message ?? '';
    Widget row({
      required String label,
      required Color color,
      required String detail,
      String? by,
      DateTime? at,
    }) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.neutral.white.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: app.styles.m.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          Expanded(
            // selectable: a failed check shows the server's error
            child: SelectionArea(
              child: Text(
                detail,
                style: app.styles.m.copyWith(color: colors.neutral.grey3),
              ),
            ),
          ),
          if (by != null)
            SizedBox(
              width: 150,
              child: Text(
                by,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: app.styles.s.copyWith(color: colors.neutral.grey3),
              ),
            ),
          ?(at == null ? null : AppDateTime(time: at)),
        ],
      ),
    );
    final checks = [
      for (final e in history ?? const <ActivityEvent>[])
        if (e.check case final check?) (e, check),
    ];
    return DetailPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailPanelTitle(
            t.checksTitle,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 16,
              children: [
                Text(
                  t.checksRule,
                  style: app.styles.s.copyWith(color: colors.neutral.grey4),
                ),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    ActivityScreen.navigator.go(
                      workspace: widget.workspace,
                      query: ActivityView.events.query,
                    );
                  },
                  child: Text(
                    t.allInActivity,
                    style: app.styles.m.copyWith(
                      color: colors.primary.primaryFaded,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.testing)
            row(label: t.testing, color: colors.status.running, detail: ''),
          if (checks.isEmpty)
            if (!widget.testing || widget.check != null)
              row(
                label: ConnectionStatusLabel.labelOf(widget.check),
                color: ConnectionStatusLabel.colorOf(widget.check),
                detail: detailOf(widget.check),
                at: widget.check?.checkedAt,
              )
            else
              const SizedBox.shrink()
          else
            for (final (e, check) in checks)
              row(
                label: ConnectionStatusLabel.labelOf(check),
                color: ConnectionStatusLabel.colorOf(check),
                detail: detailOf(check),
                by: e.actorKind == ActorKinds.system
                    ? t.byRun(name: e.actorName)
                    : t.byTest(name: e.actorName),
                at: e.createdAt,
              ),
        ],
      ),
    );
  }
}
