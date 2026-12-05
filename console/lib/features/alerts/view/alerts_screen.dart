import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AlertsScreenNavigator extends SectionNavigator {
  @override
  String get name => RouteNames.alerts;

  @override
  Widget builder(BuildContext context, GoRouterState state) {
    return AlertsScreen(workspace: state.pathParameters[RouteNames.slugParam]!);
  }
}

/// How each type of alert shows
abstract class AlertTypeLook {
  static String labelOf(String type) => type == AlertTypes.email
      ? app.intl.alerts.email
      : app.intl.alerts.webhook;

  static String subOf(String type) => type == AlertTypes.email
      ? app.intl.alerts.emailSub
      : app.intl.alerts.webhookSub;

  static TypeLook lookOf(String type) => type == AlertTypes.email
      ? TypeLook.icon(
          '@',
          app.colors.brand.mysql,
          app.assets.icons.actions.mail,
        )
      : TypeLook.icon(
          'WH',
          app.colors.brand.postgres,
          app.assets.icons.actions.link,
        );
}

/// The alerts of a workspace: who is told when a backup fails, how the last
/// send went, and whether each one is on
class AlertsScreen extends StatefulWidget {
  static final AlertsScreenNavigator navigator = AlertsScreenNavigator();

  final String workspace;

  const AlertsScreen({required this.workspace, super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  late final AlertsCubit cubit;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    cubit = context.read<AlertsCubit>();
    _load();
  }

  @override
  void didUpdateWidget(covariant AlertsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _load() {
    _searchController.clear();
    cubit
      ..load(widget.workspace)
      ..clearFilters();
  }

  void _clearFilters() {
    _searchController.clear();
    cubit.clearFilters();
  }

  void _openForm([AlertModel? alert]) => AlertForm.navigator.open(
    context,
    workspace: widget.workspace,
    alert: alert,
  );

  void _confirmDelete(AlertModel alert) {
    ConfirmDialog.show(
      title: app.intl.alerts.deleteTitle(name: alert.name),
      description: app.intl.alerts.deleteConfirm,
      confirmTitle: app.intl.common.delete,
      confirmColor: app.colors.primary.errorAction,
      confirmAction: () => cubit.delete(alert),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workspaceName = context.select<WorkspacesCubit, String>(
      (c) => c.state.data.current?.name ?? widget.workspace,
    );
    final t = app.intl.alerts;
    return Scaffold(
      backgroundColor: app.colors.primary.background2,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: t.title,
            workspace: workspaceName,
            description: t.description,
            info: t.info,
            actions: [
              BlocBuilder<AlertsCubit, AlertsState>(
                builder: (context, state) => AppRefreshButton(
                  onPressed: cubit.reload,
                  loading: state is AlertsSearchingState && state.data.loaded,
                ),
              ),
              PrimaryButton.primary(
                onPressed: () => _openForm(),
                title: t.create,
                icon: app.assets.icons.actions.add,
                color: app.colors.primary.primaryAction,
                h: 40,
                w: 160,
              ),
            ],
          ),
          Expanded(
            child: PagePanel(
              child: BlocConsumer<AlertsCubit, AlertsState>(
                listener: _onState,
                builder: (context, state) {
                  if (!state.data.loaded) {
                    return state is AlertsSearchErrorState
                        ? ErrorPage.of(state.exception, onRetry: cubit.reload)
                        : _buildSkeleton();
                  }
                  // the search stays in place: only the rows scroll
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: app.dimensions.padding.xxl,
                      vertical: app.dimensions.padding.xl,
                    ),
                    child: _buildTable(state.data),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onState(BuildContext context, AlertsState state) {
    if (state is AlertsActingState) {
      app.loading.show();
    } else {
      app.loading.hide();
    }
    final t = app.intl.alerts;
    final done = switch (state) {
      AlertsDeletedOkState(:final alert) => t.deleted(name: alert.name),
      AlertsEnabledOkState(:final alert) =>
        alert.enabled
            ? t.enabled(name: alert.name)
            : t.disabled(name: alert.name),
      AlertsTestedState(:final alert, :final send) when send.sent => t.testSent(
        name: alert.name,
      ),
      _ => null,
    };
    if (done != null) {
      app.snack.showSuccess(message: done, context: app.context);
    }
    final failed = switch (state) {
      AlertsActingErrorState(:final exception) => exception.intlMessage,
      AlertsTestedState(:final alert, :final send) when !send.sent =>
        t.testFailed(name: alert.name, error: send.message ?? ''),
      _ => null,
    };
    if (failed != null) {
      app.snack.showError(message: failed, context: app.context);
    }
  }

  List<AppTableColumn> get _columns {
    final t = app.intl.alerts;
    return [
      AppTableColumn(t.columnName, flex: 14),
      AppTableColumn(t.columnType, flex: 8),
      AppTableColumn(t.columnSendsTo, flex: 14),
      AppTableColumn(t.columnLastSend, flex: 14),
      AppTableColumn(t.columnStatus, flex: 7),
      const AppTableColumn.actions(width: 52),
    ];
  }

  Widget _buildSkeleton() => AppShimmer(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: app.dimensions.padding.xxl,
        vertical: app.dimensions.padding.xl,
      ),
      child: AppSimpleTable(
        toolbar: AppSkeleton.toolbar(const [96]),
        columns: _columns,
        rows: [
          for (final f in const [0.62, 0.48, 0.7])
            AppTableRow([
              AppSkeleton.named(f),
              const AppSkeleton(width: 70, height: 11, dim: true),
              AppSkeleton(factor: 1.2 - f, height: 11, dim: true),
              AppSkeleton(factor: f - 0.04, height: 11, dim: true),
              const AppSkeleton(width: 60, height: 11, dim: true),
              const AppActionSkeleton(),
            ]),
        ],
      ),
    ),
  );

  Widget _buildTable(AlertsData data) {
    final t = app.intl.alerts;
    return AppSimpleTable(
      fill: true,
      toolbar: Row(
        children: [
          Expanded(
            child: AppTextSearchField(
              controller: _searchController,
              hint: t.search,
              // filters the alerts already loaded: no wait
              delay: 0,
              onSearch: cubit.search,
            ),
          ),
          app.dimensions.padding.sm.gap(),
          _buildFilter(data),
        ],
      ),
      columns: _columns,
      onReorder: cubit.reorder,
      reorderBlocked: data.filtered ? app.intl.common.clearToReorder : null,
      rows: [
        for (final alert in data.visibleAlerts)
          AppTableRow(_buildCells(alert), id: alert.id),
      ],
      placeholder: data.alerts.isEmpty
          ? AppTablePlaceholder(
              title: t.emptyTitle,
              description: t.emptyDescription,
              action: t.create,
              onPressed: () => _openForm(),
            )
          : data.visibleAlerts.isEmpty
          ? AppTablePlaceholder(
              title: app.intl.common.noMatches,
              action: app.intl.common.clearSearch,
              onPressed: _clearFilters,
            )
          : null,
    );
  }

  Widget _buildFilter(AlertsData data) {
    final t = app.intl.alerts;
    final alerts = data.alerts;
    int count(String skip, bool Function(AlertModel) where) =>
        alerts.where((a) => data.matches(a, skip: skip) && where(a)).length;
    return AppFilterButton(
      columnWidth: 200,
      activeCount: data.activeFilters,
      onClear: _clearFilters,
      note: app.intl.common.shownOf(
        shown: data.visibleAlerts.length,
        total: alerts.length,
      ),
      groups: [
        AppFilterGroup(
          title: t.filterType,
          options: [
            AppFilterOption(
              label: app.intl.common.all,
              selected: data.type == null,
              count: count('type', (_) => true),
              onTap: () => cubit.filterType(null),
            ),
            for (final type in AlertTypes.all)
              AppFilterOption(
                label: AlertTypeLook.labelOf(type),
                selected: data.type == type,
                count: count('type', (a) => a.type == type),
                onTap: () => cubit.filterType(type),
              ),
          ],
        ),
        AppFilterGroup(
          title: t.filterStatus,
          options: [
            AppFilterOption(
              label: app.intl.common.all,
              selected: data.enabled == null,
              count: count('enabled', (_) => true),
              onTap: () => cubit.filterEnabled(null),
            ),
            for (final enabled in const [true, false])
              AppFilterOption(
                label: enabled ? t.active : t.inactive,
                selected: data.enabled == enabled,
                count: count('enabled', (a) => a.enabled == enabled),
                onTap: () => cubit.filterEnabled(enabled),
              ),
          ],
        ),
      ],
    );
  }

  /// `2 h ago`, counted on the clock of the browser
  static String ago(DateTime at, [DateTime? now]) {
    final t = app.intl.alerts;
    final passed = (now ?? DateTime.now()).difference(at);
    if (passed.inMinutes < 1) return t.justNow;
    if (passed.inHours < 1) return t.minutesAgo(n: passed.inMinutes);
    if (passed.inDays < 1) return t.hoursAgo(n: passed.inHours);
    return t.daysAgo(n: passed.inDays);
  }

  List<Widget> _buildCells(AlertModel alert) {
    final t = app.intl.alerts;
    final colors = app.colors;
    final muted = app.styles.m.copyWith(color: colors.neutral.grey3);
    final send = alert.lastSend;
    final sendColor = send == null
        ? colors.neutral.grey4
        : send.sent
        ? colors.status.success
        : colors.status.error;
    final statusColor = alert.enabled
        ? colors.status.success
        : colors.neutral.grey4;
    return [
      Opacity(
        opacity: alert.enabled ? 1 : 0.6,
        child: Row(
          children: [
            TypeBadge(look: AlertTypeLook.lookOf(alert.type)),
            10.gap(),
            Flexible(
              child: InkWell(
                onTap: () => _openForm(alert),
                child: Text(
                  alert.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
      Text(AlertTypeLook.labelOf(alert.type), style: muted),
      Text(
        alert.sendsTo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.mono.copyWith(fontSize: 12, color: colors.neutral.grey3),
      ),
      Tooltip(
        message: send == null
            ? t.nothingSent
            : app.intl.time.utc(
                time: app.dateFormatter.time.format(send.sentAt.toUtc()),
              ),
        child: send == null
            ? Text('—', style: muted.copyWith(color: sendColor))
            : Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: sendColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  8.gap(),
                  Flexible(
                    child: Text(
                      send.sent
                          ? '${t.sent} · ${ago(send.sentAt)}'
                          : '${t.failed} · ${send.message ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: app.styles.m.copyWith(color: sendColor),
                    ),
                  ),
                ],
              ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            alert.enabled ? t.active : t.inactive,
            style: app.styles.s.copyWith(
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ),
      ),
      AppRowMenu(
        tooltip: app.intl.common.optionsFor(name: alert.name),
        items: [
          AppRowMenuItem(
            label: app.intl.common.edit,
            icon: app.assets.icons.actions.edit,
            onTap: () => _openForm(alert),
          ),
          AppRowMenuItem(
            label: t.sendTest,
            icon: app.assets.icons.actions.send,
            onTap: () => cubit.test(alert),
          ),
          AppRowMenuItem(
            label: alert.enabled ? t.disable : t.enable,
            icon: app.assets.icons.actions.power,
            onTap: () => cubit.setEnabled(alert, !alert.enabled),
          ),
          AppRowMenuItem(
            label: app.intl.common.delete,
            icon: app.assets.icons.actions.delete,
            danger: true,
            divided: true,
            onTap: () => _confirmDelete(alert),
          ),
        ],
      ),
    ];
  }
}
