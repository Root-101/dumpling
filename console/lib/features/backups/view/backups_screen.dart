import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class BackupsScreenNavigator extends SectionNavigator {
  @override
  String get name => RouteNames.backups;

  @override
  String get itemName => RouteNames.backupRun;

  @override
  String get itemPath => RouteNames.runs;

  @override
  Widget builder(BuildContext context, GoRouterState state) {
    return BackupsScreen(
      workspace: state.pathParameters[RouteNames.slugParam]!,
      openId: state.pathParameters[RouteNames.idParam],
    );
  }
}

/// The home of a workspace: how its backups are doing, and when each one
/// ran and runs next. A row opens its recent runs; its menu edits the config
/// (the dialog of the canvas), runs it or deletes it
class BackupsScreen extends StatefulWidget {
  static final BackupsScreenNavigator navigator = BackupsScreenNavigator();

  final String workspace;

  /// The run whose dialog the URL opens (`backups/runs/{id}`)
  final String? openId;

  const BackupsScreen({required this.workspace, this.openId, super.key});

  static Color colorOf(BackupHealth health) => switch (health) {
    BackupHealth.healthy => app.colors.status.success,
    BackupHealth.failing => app.colors.status.error,
    BackupHealth.running => app.colors.status.running,
    BackupHealth.neverRan || BackupHealth.paused => app.colors.status.pending,
  };

  /// As the run log says it: *Success*, *Failed*, *Running*
  static String labelOf(BackupHealth health) => switch (health) {
    BackupHealth.healthy => app.intl.canvas.runStatus.success,
    BackupHealth.failing => app.intl.canvas.runStatus.failed,
    BackupHealth.running => app.intl.canvas.runStatus.running,
    BackupHealth.neverRan => app.intl.canvas.neverRun,
    BackupHealth.paused => app.intl.backups.paused,
  };

  @override
  State<BackupsScreen> createState() => _BackupsScreenState();
}

class _BackupsScreenState extends State<BackupsScreen> with UrlDialog {
  late final BackupsCubit cubit;
  final _searchController = TextEditingController();

  /// The configs whose row is open
  final Set<String> _open = {};

  @override
  void initState() {
    super.initState();
    cubit = context.read<BackupsCubit>();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _followUrl());
  }

  @override
  void didUpdateWidget(covariant BackupsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) _load();
    _followUrl();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _load() {
    _searchController.clear();
    _open.clear();
    cubit
      ..load(widget.workspace)
      ..clearFilters();
  }

  void _clearFilters() {
    _searchController.clear();
    cubit.clearFilters();
  }

  void _openCanvas() => CanvasScreen.navigator.go(workspace: widget.workspace);

  /// The backups, and the recent runs of the ones open
  Future<void> _reload() async {
    await cubit.reload();
    for (final id in _open) {
      cubit.loadRecent(id);
    }
  }

  void _toggle(BackupRow backup) {
    final id = backup.config.id;
    final open = !_open.contains(id);
    setState(() => open ? _open.add(id) : _open.remove(id));
    // every time it opens: the runs may be new
    if (open) cubit.loadRecent(id);
  }

  void _edit(BackupRow backup) {
    ConfigDialog.navigator.open(
      config: backup.config,
      source: backup.source,
      destination: backup.destination,
      onSave: cubit.save,
      nextDeletes: (last, days) =>
          cubit.nextDeletes(backup.config.id, keepLast: last, keepDays: days),
      onDelete: () => _confirmDelete(backup),
    );
  }

  void _copyConfigId(BackupRow backup) {
    Clipboard.setData(ClipboardData(text: backup.config.id));
    app.snack.showSuccess(message: app.intl.common.copied, context: context);
  }

  void _confirmDelete(BackupRow backup) {
    ConfirmDialog.show(
      title: app.intl.backups.deleteTitle(name: backup.config.name),
      description: app.intl.backups.deleteConfirm,
      confirmTitle: app.intl.common.delete,
      confirmColor: app.colors.primary.errorAction,
      confirmAction: () => cubit.delete(backup),
    );
  }

  void _viewLastRun(BackupRow backup) {
    final last = backup.config.lastRun;
    if (last == null) return;
    BackupsScreen.navigator.open(workspace: widget.workspace, id: last.id);
  }

  /// The run of the URL (`backups/runs/{id}`) over the backups
  void _followUrl() {
    followUrl(
      widget.openId,
      show: (id) async {
        final run = await context.read<RunsCubit>().find(widget.workspace, id);
        if (run == null) return false;
        await RunDialog.navigator.open(run, workspace: widget.workspace);
        return true;
      },
      leave: () => BackupsScreen.navigator.go(workspace: widget.workspace),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = app.intl.backups;
    final workspaceName = context.select<WorkspacesCubit, String>(
      (c) => c.state.data.current?.name ?? widget.workspace,
    );
    return Scaffold(
      backgroundColor: app.colors.primary.background2,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: t.title,
            workspace: workspaceName,
            description: t.description,
            actions: [
              BlocBuilder<BackupsCubit, BackupsState>(
                builder: (context, state) => AppRefreshButton(
                  onPressed: _reload,
                  loading: state is BackupsSearchingState && state.data.loaded,
                ),
              ),
              PrimaryButton.primary(
                onPressed: _openCanvas,
                title: t.newBackup,
                icon: app.assets.icons.actions.add,
                color: app.colors.primary.primaryAction,
                h: 40,
                horizontalPadding: 18,
              ),
            ],
          ),
          Expanded(
            child: PagePanel(
              child: BlocConsumer<BackupsCubit, BackupsState>(
                listener: _onState,
                builder: (context, state) {
                  if (!state.data.loaded) {
                    return state is BackupsSearchErrorState
                        ? ErrorPage.of(state.exception, onRetry: cubit.reload)
                        : _buildSkeleton(state.data);
                  }
                  // the summary stays in place: only the rows scroll
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: app.dimensions.padding.xxl,
                      vertical: app.dimensions.padding.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // loaded, then the service stopped answering
                        if (state is BackupsSearchErrorState &&
                            state.exception.type ==
                                GlobalExceptionType.offline) ...[
                          OfflineBanner(onRetry: cubit.reload),
                          SizedBox(height: app.dimensions.padding.l),
                        ],
                        _buildSummary(state.data),
                        SizedBox(height: app.dimensions.padding.l),
                        Flexible(child: _buildTable(state.data)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onState(BuildContext context, BackupsState state) {
    if (state is BackupsDeletingState) {
      app.loading.show();
    } else {
      app.loading.hide();
    }
    if (state is BackupsRanNowOkState) {
      final run = state.run;
      if (run.status == RunStatus.success) {
        app.snack.showSuccess(
          message: app.intl.canvas.run.done(
            name: state.name,
            size: app.storageFormatter.formatSize(run.sizeBytes ?? 0),
          ),
          context: app.context,
        );
      } else {
        app.snack.showError(
          message: app.intl.canvas.run.failed(
            name: state.name,
            error: run.error ?? '',
          ),
          context: app.context,
        );
      }
    }
    if (state is BackupsSavedOkState) {
      app.snack.showSuccess(
        message: app.intl.backups.saved(name: state.name),
        context: app.context,
      );
    }
    if (state is BackupsDeletedOkState) {
      app.snack.showSuccess(
        message: app.intl.backups.deleted(name: state.name),
        context: app.context,
      );
    }
    // a failed save stays in its dialog, which shows it
    final failed = switch (state) {
      BackupsLoadingRecentErrorState(:final exception) ||
      BackupsDeletingErrorState(:final exception) ||
      BackupsRunningNowErrorState(:final exception) ||
      BackupsReorderingErrorState(:final exception) => exception,
      _ => null,
    };
    if (failed != null) {
      app.snack.showError(message: failed.intlMessage, context: app.context);
    }
  }

  Widget _buildSummary(BackupsData data) {
    final t = app.intl.backups;
    final next = data.next;
    final at = next?.config.nextRun;
    final healthy = data.count(BackupHealth.healthy);
    final failing = data.count(BackupHealth.failing);
    return Row(
      spacing: 12,
      children: [
        DetailStat(
          t.healthy,
          '$healthy',
          t.healthySub,
          tone: healthy > 0 ? app.colors.status.success : null,
        ),
        DetailStat(
          t.failing,
          '$failing',
          t.failingSub,
          tone: failing > 0 ? app.colors.status.error : null,
          alert: failing > 0,
        ),
        _EverySecond(
          onTick: () => _reloadOnceDue(at),
          builder: (_) => DetailStat(
            t.nextBackupIn,
            at == null ? '—' : _dueText(at) ?? _until(at),
            next == null ? t.nothingScheduled : next.source.name,
          ),
        ),
      ],
    );
  }

  /// The schedule as the design says it: `Every hour`, `Daily at 02:30`,
  /// `Sundays at 03:00`, `Every 6 hours`; any other cron, its kind
  static String _scheduleText(String cron) {
    final t = app.intl.backups;
    final f = cron.trim().split(RegExp(r'\s+'));
    String time() => '${f[1].padLeft(2, '0')}:${f[0].padLeft(2, '0')}';
    final every = f.length == 5 && f[0] == '0' && f[2] == '*' && f[3] == '*'
        ? RegExp(r'^\*/(\d+)$').firstMatch(f[1])
        : null;
    if (every != null && f[4] == '*') {
      return t.everyHours(n: int.parse(every.group(1)!));
    }
    return switch (Frequency.of(cron)) {
      Frequency.hourly =>
        f[0] == '0' ? t.everyHour : t.everyHourAt(minute: f[0].padLeft(2, '0')),
      Frequency.daily => t.dailyAt(time: time()),
      Frequency.weekly => t.sundaysAt(time: time()),
      Frequency.cron => Frequency.cron.label,
    };
  }

  /// The next run the list was reloaded for, so a due one reloads it once
  DateTime? _reloadedFor;

  /// Once the next backup is due (and a moment for the service to start it
  /// and plan the next one), the list again: its run and the new countdown
  void _reloadOnceDue(DateTime? at) {
    if (at == null || at == _reloadedFor) return;
    if (app.clock.now().isBefore(at.add(const Duration(seconds: 3)))) return;
    _reloadedFor = at;
    _reload();
  }

  /// Whether the list is reloading for [at], a next run already due: its row
  /// shows it, the rest reload without a sign
  bool _updating(DateTime? at) =>
      at != null &&
      cubit.state is BackupsSearchingState &&
      !app.clock.now().isBefore(at);

  /// Once [at] is due: `Updating in 3…`, `2…`, `1…` until the list reloads,
  /// and `Updating…` while it does; null before it is due (and after, if the
  /// reload still has it due: then `0 s`)
  String? _dueText(DateTime at) {
    final late = app.clock.now().difference(at);
    if (late.isNegative) return null;
    if (_updating(at)) return app.intl.backups.updating;
    final left = 3 - late.inSeconds;
    return left > 0 ? app.intl.backups.updatingIn(seconds: left) : null;
  }

  /// `30 d 5 h`, `11 h 45 min`, `3 min 10 s`, and under a minute only the seconds
  /// (`20 s`, `0 s` once it is due)
  static String _until(DateTime at) {
    final d = at.difference(app.clock.now());
    if (d.inMinutes < 1) return '${d.inSeconds.clamp(0, 59)} s';
    return RunsScreen.durationOf(d);
  }

  List<AppTableColumn> _columns(BackupsData data) {
    final t = app.intl.backups;
    return [
      AppTableColumn(t.columnStatus, width: 68),
      AppTableColumn(t.columnSource, flex: 110),
      AppTableColumn(t.columnConfig, flex: 115),
      AppTableColumn(t.columnDestination, flex: 135),
      AppTableColumn(t.columnSchedule, flex: 100),
      AppTableColumn(
        [
          t.columnLastRun,
          if (data.sort == BackupSort.lastRun) '↓',
          if (data.sort == BackupSort.lastRunOldest) '↑',
        ].join(' '),
        flex: 125,
      ),
      AppTableColumn(
        [t.columnNextRun, if (data.sort == BackupSort.nextRun) '↑'].join(' '),
        flex: 100,
      ),
      const AppTableColumn.actions(width: 144),
    ];
  }

  /// While they load: the summary and the table as they will be, in blocks
  Widget _buildSkeleton(BackupsData data) => AppShimmer(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: app.dimensions.padding.xxl,
        vertical: app.dimensions.padding.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: app.dimensions.padding.l,
        children: [
          Row(
            spacing: 12,
            children: [
              for (var i = 0; i < 3; i++)
                const Expanded(child: AppStatSkeleton()),
            ],
          ),
          AppSimpleTable(
            minWidth: 1120,
            toolbar: AppSkeleton.toolbar(const [96, 168]),
            columns: _columns(data),
            rows: [
              for (final f in const [0.62, 0.48, 0.7, 0.55, 0.66, 0.5])
                AppTableRow([
                  const AppSkeleton(width: 30, height: 30, radius: 8),
                  AppSkeleton.named(f, 0.4),
                  AppSkeleton.lines(f + 0.04, 0.8),
                  AppSkeleton.lines(1.2 - f, 0.44),
                  AppSkeleton.lines(0.5, 0.64),
                  AppSkeleton.lines(0.78, 0.56),
                  AppSkeleton.lines(f + 0.1, 0.48),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 6,
                    children: [
                      AppSkeleton(width: 36, height: 36, radius: 8),
                      AppSkeleton(width: 36, height: 36, radius: 8),
                      AppSkeleton(width: 28, height: 36, radius: 8),
                    ],
                  ),
                ], minHeight: 64),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildTable(BackupsData data) {
    final t = app.intl.backups;
    final format = app.dateFormatter.time;
    return AppSimpleTable(
      fill: true,
      minWidth: 1120,
      toolbar: Row(
        children: [
          Expanded(
            child: AppTextSearchField(
              controller: _searchController,
              hint: t.search,
              // filters the backups already loaded: no wait
              delay: 0,
              onSearch: cubit.search,
            ),
          ),
          app.dimensions.padding.sm.gap(),
          _buildFilter(data),
          app.dimensions.padding.sm.gap(),
          _SortButton(value: data.sort, onChanged: cubit.sort),
        ],
      ),
      columns: _columns(data),
      // dragging only in the manual sort, and with every row shown
      onReorder: data.sort == BackupSort.manual ? cubit.reorder : null,
      reorderBlocked: data.filtered ? app.intl.common.clearToReorder : null,
      rows: [
        for (final backup in data.visible)
          AppTableRow(
            _buildCells(backup),
            id: backup.config.id,
            minHeight: 64,
            onTap: () => _toggle(backup),
            background: _open.contains(backup.config.id)
                ? app.colors.surface.control.withValues(alpha: 0.35)
                : null,
            expanded: _open.contains(backup.config.id)
                ? _RecentRuns(
                    runs: data.recent[backup.config.id],
                    workspace: widget.workspace,
                    onEdit: () => _edit(backup),
                  )
                : null,
          ),
      ],
      hint: data.backups.isEmpty
          ? null
          : t.showing(shown: data.visible.length, total: data.backups.length),
      hintEnd: data.backups.isEmpty
          ? null
          // the clock goes on between the loads of the screen
          : _EverySecond(
              builder: (_) {
                final now = app.clock.now();
                return Text(
                  t.timesNote(
                    utc: format.format(now.toUtc()),
                    local: format.format(now),
                  ),
                );
              },
            ),
      placeholder: data.backups.isEmpty
          ? AppTablePlaceholder(
              title: app.intl.workspaces.noBackups,
              description: t.emptyDescription,
              action: t.openEditor,
              onPressed: _openCanvas,
            )
          : data.visible.isEmpty
          ? AppTablePlaceholder(
              title: app.intl.common.noMatches,
              action: app.intl.common.clearSearch,
              onPressed: _clearFilters,
            )
          : null,
    );
  }

  Widget _buildFilter(BackupsData data) {
    final t = app.intl.backups;
    final sources = {for (final b in data.backups) b.source.id: b.source};
    final destinations = {
      for (final b in data.backups) b.destination.id: b.destination,
    };
    return AppFilterButton(
      activeCount: data.activeFilters,
      onClear: _clearFilters,
      note: t.shown(shown: data.visible.length, total: data.backups.length),
      groups: [
        AppFilterGroup(
          title: t.columnSource,
          options: [
            AppFilterOption(
              label: t.allSources,
              selected: data.sourceId == null,
              count: data.backups.length,
              onTap: () => cubit.filterSource(null),
            ),
            for (final s in sources.values)
              AppFilterOption(
                label: s.name,
                leading: TypeBadge(look: s.look, size: 24),
                selected: data.sourceId == s.id,
                count: data.backups.where((b) => b.source.id == s.id).length,
                onTap: () => cubit.filterSource(s.id),
              ),
          ],
        ),
        AppFilterGroup(
          title: t.columnDestination,
          options: [
            AppFilterOption(
              label: t.allDestinations,
              selected: data.destinationId == null,
              count: data.backups.length,
              onTap: () => cubit.filterDestination(null),
            ),
            for (final d in destinations.values)
              AppFilterOption(
                label: d.name,
                leading: TypeBadge(
                  look: DestinationTypeLook.lookOf(d.type),
                  size: 24,
                ),
                selected: data.destinationId == d.id,
                count: data.backups
                    .where((b) => b.destination.id == d.id)
                    .length,
                onTap: () => cubit.filterDestination(d.id),
              ),
          ],
        ),
        AppFilterGroup(
          title: t.columnStatus,
          options: [
            AppFilterOption(
              label: app.intl.common.all,
              selected: data.health == null,
              count: data.backups.length,
              onTap: () => cubit.filterHealth(null),
            ),
            for (final health in BackupHealth.values)
              if (data.count(health) > 0 || data.health == health)
                AppFilterOption(
                  label: BackupsScreen.labelOf(health),
                  leading: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: BackupsScreen.colorOf(health),
                      shape: BoxShape.circle,
                    ),
                  ),
                  selected: data.health == health,
                  count: data.count(health),
                  onTap: () => cubit.filterHealth(health),
                ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildCells(BackupRow backup) {
    final t = app.intl.backups;
    final c = backup.config;
    final health = backup.health;
    final colors = app.colors;
    final muted = app.styles.s.copyWith(color: colors.neutral.grey4);
    final small = app.styles.xs.copyWith(color: colors.neutral.grey4);
    final schedule = c.schedule;
    final last = c.lastRun;
    final next = c.nextRun;
    final dest = backup.destination;
    final folder = c.folderId == null ? '' : FolderPath.show(c.folderId!);
    final region = dest.settings['region'];
    final open = _open.contains(c.id);
    final running = health == BackupHealth.running;
    return [
      _StatusChip(
        health: health,
        queued: last?.status == RunStatus.queued,
        updating: _updating(next),
      ),
      Row(
        children: [
          TypeBadge(look: backup.source.look),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  backup.source.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  SourceTypeLook.labelOf(backup.source.type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ],
            ),
          ),
        ],
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            c.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          AppCopyId(id: c.id, tooltip: t.copyConfigId, fontSize: 11),
        ],
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${dest.bucket}$folder',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.mono.copyWith(fontSize: 12),
          ),
          Text(
            [
              dest.name,
              if (region is String && region.isNotEmpty) region,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
        ],
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            !c.enabled
                ? app.intl.canvas.disabled
                : schedule == null
                ? app.intl.canvas.workspaceDefault
                : _scheduleText(schedule),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // disabled: no cron, it doesn't run
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (schedule != null && c.enabled)
                Text(schedule, style: AppText.mono.copyWith(fontSize: 11)),
              RetentionMark(c),
            ],
          ),
        ],
      ),
      if (last == null)
        Text(app.intl.canvas.neverRun, style: muted)
      else
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDateTime(
              time: last.startedAt,
              alignment: CrossAxisAlignment.start,
              style: app.styles.m.copyWith(
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
            Text(
              switch (last.status) {
                RunStatus.success =>
                  last.sizeBytes == null
                      ? ''
                      : app.storageFormatter.formatSize(last.sizeBytes!),
                RunStatus.failed => last.error ?? '',
                RunStatus.queued => app.intl.canvas.runStatus.queued,
                RunStatus.running => switch ((
                  RunsScreen.durationOf(
                    app.clock.now().difference(last.startedAt),
                  ),
                  last.percent,
                )) {
                  (final time, final percent?) => t.startedAgoOf(
                    time: time,
                    percent: percent,
                  ),
                  (final time, null) => t.startedAgo(time: time),
                },
              },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: app.styles.s.copyWith(
                color: last.status == RunStatus.failed
                    ? colors.status.error
                    : colors.neutral.grey4,
              ),
            ),
          ],
        ),
      if (next == null)
        Text(c.enabled ? '—' : t.paused, style: muted)
      else
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDateTime(
              time: next,
              alignment: CrossAxisAlignment.start,
              style: app.styles.m.copyWith(
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
            _EverySecond(
              builder: (_) => Text(
                _dueText(next) ?? t.inTime(time: _until(next)),
                style: small,
              ),
            ),
          ],
        ),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 6,
        children: [
          PrimaryButton.svgIcon(
            icon: app.assets.icons.actions.play,
            tooltipMessage: t.runNowFor(name: backup.source.name),
            iconSize: 15,
            onPressed: running ? null : () => cubit.runNow(backup),
          ),
          // the chevron turned, so not svgIcon: same look as Run now
          Tooltip(
            message: open ? t.hideRuns : t.showRuns,
            child: PrimaryButton(
              onPressed: () => _toggle(backup),
              color: colors.primary.background3.withValues(alpha: 0.75),
              title: '',
              w: 36,
              h: 36,
              icon: Transform.rotate(
                angle: open ? -1.5708 : 1.5708,
                child: app.assets.icons.actions.chevron.build(
                  size: 15,
                  color: colors.neutral.grey2,
                ),
              ),
            ),
          ),
          AppRowMenu(
            tooltip: t.moreFor(name: backup.source.name),
            items: [
              AppRowMenuItem(
                label: t.viewLastRun,
                icon: app.assets.icons.actions.view,
                enabled: last != null,
                onTap: () => _viewLastRun(backup),
              ),
              AppRowMenuItem(
                label: t.editConfig,
                icon: app.assets.icons.actions.edit,
                onTap: () => _edit(backup),
              ),
              AppRowMenuItem(
                label: t.copyConfigId,
                icon: app.assets.icons.actions.duplicate,
                onTap: () => _copyConfigId(backup),
              ),
              AppRowMenuItem(
                label: app.intl.canvas.run.button,
                icon: app.assets.icons.actions.play,
                enabled: !running,
                onTap: () => cubit.runNow(backup),
              ),
              AppRowMenuItem(
                label: t.deleteBackup,
                icon: app.assets.icons.actions.delete,
                danger: true,
                divided: true,
                onTap: () => _confirmDelete(backup),
              ),
            ],
          ),
        ],
      ),
    ];
  }
}

/// The status as a square on its tint: the ring of the run log while it
/// runs, an hourglass while it waits its turn, ✓ or ✕ for how the last one
/// ended, a dot for *Never run* and *Paused*. Its label is the tooltip.
class _StatusChip extends StatelessWidget {
  final BackupHealth health;

  /// Its run waits for the one before (shown as running otherwise)
  final bool queued;

  /// The list reloads for its next run, already due
  final bool updating;

  const _StatusChip({
    required this.health,
    this.queued = false,
    this.updating = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = updating
        ? app.colors.status.running
        : BackupsScreen.colorOf(health);
    final icons = app.assets.icons.actions;
    final label = updating
        ? app.intl.common.loading
        : queued
        ? app.intl.canvas.runStatus.queued
        : BackupsScreen.labelOf(health);
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: switch (health) {
            _ when queued && !updating => icons.queued.build(
              size: 15,
              color: color,
            ),
            _ when updating => RunProgressRing(size: 15, color: color),
            BackupHealth.running => RunProgressRing(size: 15, color: color),
            BackupHealth.healthy => icons.check.build(size: 15, color: color),
            BackupHealth.failing => icons.close.build(size: 14, color: color),
            BackupHealth.neverRan || BackupHealth.paused => Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          },
        ),
      ),
    );
  }
}

/// `Sort: Last backup` and its menu
class _SortButton extends StatelessWidget {
  final BackupSort value;
  final ValueChanged<BackupSort> onChanged;

  const _SortButton({required this.value, required this.onChanged});

  static (String, String) labelsOf(BackupSort sort) {
    final t = app.intl.backups;
    return switch (sort) {
      BackupSort.lastRun => (t.sortLast, t.sortLastSub),
      BackupSort.lastRunOldest => (t.sortLastOld, t.sortLastOldSub),
      BackupSort.nextRun => (t.sortNext, t.sortNextSub),
      BackupSort.name => (t.sortName, t.sortNameSub),
      BackupSort.manual => (t.sortManual, t.sortManualSub),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    final t = app.intl.backups;
    return PopupMenuButton<BackupSort>(
      tooltip: t.sortBy,
      color: colors.primary.backgroundForm,
      elevation: 8,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints.tightFor(width: 260),
      menuPadding: const EdgeInsets.all(6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colors.neutral.grey5),
      ),
      onSelected: onChanged,
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(t.sortBy.toUpperCase(), style: DetailPanelTitle.style),
        ),
        for (final sort in BackupSort.values)
          PopupMenuItem(
            value: sort,
            height: 42,
            padding: EdgeInsets.zero,
            child: Container(
              height: 40,
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: sort == value
                    ? colors.primary.primaryLight.withValues(alpha: 0.14)
                    : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                spacing: 8,
                children: [
                  SizedBox(
                    width: 14,
                    child: sort == value
                        ? app.assets.icons.actions.check.build(
                            size: 14,
                            color: colors.primary.primaryLight,
                          )
                        : null,
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        labelsOf(sort).$1,
                        style: app.styles.m.copyWith(
                          color: sort == value
                              ? colors.neutral.white
                              : colors.neutral.grey2,
                        ),
                      ),
                      Text(
                        labelsOf(sort).$2,
                        style: app.styles.xs.copyWith(
                          color: colors.neutral.grey4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 14, right: 12),
        decoration: BoxDecoration(
          color: colors.surface.control,
          borderRadius: app.dimensions.border.borderRadius.s,
          border: Border.all(color: colors.neutral.grey5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            app.assets.icons.actions.sort.build(
              size: 16,
              color: colors.neutral.white,
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${t.sort} ',
                    style: TextStyle(color: colors.neutral.grey3),
                  ),
                  TextSpan(text: labelsOf(value).$1),
                ],
              ),
              style: app.styles.l.copyWith(fontWeight: FontWeight.w500),
            ),
            Transform.rotate(
              angle: 1.5708,
              child: app.assets.icons.actions.chevron.build(
                size: 14,
                color: colors.neutral.grey3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The newest runs of an open row: when (a link to its dialog), how it
/// ended, size, duration, why it ran and where the file went
class _RecentRuns extends StatelessWidget {
  /// Null while they load
  final List<RunModel>? runs;
  final String workspace;
  final VoidCallback onEdit;

  const _RecentRuns({
    required this.runs,
    required this.workspace,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final t = app.intl.backups;
    final colors = app.colors;
    final runs = this.runs;
    final divider = BorderSide(
      color: colors.neutral.white.withValues(alpha: 0.06),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(140, 4, 16, 16),
      color: colors.surface.control.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t.recentRuns.toUpperCase(),
                    style: DetailPanelTitle.style.copyWith(fontSize: 11),
                  ),
                ),
                TextButton(
                  onPressed: onEdit,
                  child: Text(
                    t.editConfig,
                    style: app.styles.s.copyWith(
                      color: colors.primary.primaryFaded,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.primary.background2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: colors.neutral.grey5.withValues(alpha: 0.7),
              ),
            ),
            child: runs == null
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                : runs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      t.noRuns,
                      style: app.styles.s.copyWith(color: colors.neutral.grey4),
                    ),
                  )
                : Column(
                    children: [
                      for (final (i, run) in runs.indexed)
                        Container(
                          decoration: BoxDecoration(
                            border: i == runs.length - 1
                                ? null
                                : Border(bottom: divider),
                          ),
                          child: _RunLine(run: run, workspace: workspace),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _RunLine extends StatelessWidget {
  final RunModel run;
  final String workspace;

  const _RunLine({required this.run, required this.workspace});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.backups;
    final colors = app.colors;
    final color = RunStatusLabel.colorOf(run.status);
    final size = run.sizeBytes;
    final text = app.styles.s.copyWith(color: colors.neutral.grey2);
    void open() =>
        BackupsScreen.navigator.open(workspace: workspace, id: run.id);
    final location = run.location?.replaceFirst('s3://', '');
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 170,
              child: AppDateTime(
                time: run.startedAt,
                alignment: CrossAxisAlignment.start,
                style: app.styles.s.copyWith(
                  color: colors.neutral.grey1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            SizedBox(
              width: 90,
              child: Row(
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
                    RunStatusLabel.labelOf(run.status),
                    style: app.styles.s.copyWith(
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 80,
              child: Text(
                size == null || run.status != RunStatus.success
                    ? (run.status == RunStatus.running ? '—' : '0 B')
                    : app.storageFormatter.formatSize(size),
                style: text,
              ),
            ),
            SizedBox(
              width: 70,
              child: Text(
                RunsScreen.durationOf(run.duration),
                style: text.copyWith(color: colors.neutral.grey4),
              ),
            ),
            SizedBox(
              width: 90,
              child: Text(
                run.manual ? t.manual : t.scheduled,
                style: text.copyWith(color: colors.neutral.grey3),
              ),
            ),
            Expanded(
              // where the file went is selectable, to copy it
              child: Row(
                spacing: 6,
                children: [
                  Flexible(
                    child: SelectionArea(
                      child: Text(
                        run.status == RunStatus.success
                            ? location ?? '—'
                            : run.status == RunStatus.running
                            ? t.uploading
                            : t.noFile,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.mono.copyWith(
                          fontSize: 12,
                          color:
                              run.status == RunStatus.success &&
                                  run.deletedAt == null
                              ? colors.brand.accent
                              : colors.neutral.grey4,
                        ),
                      ),
                    ),
                  ),
                  if (run.deletedAt != null) DeletedTag(run),
                ],
              ),
            ),
            SizedBox(
              width: 110,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: open,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 28),
                    fixedSize: const Size.fromHeight(28),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: colors.neutral.grey2,
                    textStyle: app.styles.s,
                    side: BorderSide(color: colors.neutral.grey5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: Text(
                    run.status == RunStatus.failed ? t.viewLog : t.viewDetails,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rebuilds [builder] every second, for a countdown that goes on between the
/// loads of the screen; [onTick] first, on each one
class _EverySecond extends StatefulWidget {
  final WidgetBuilder builder;
  final VoidCallback? onTick;

  const _EverySecond({required this.builder, this.onTick});

  @override
  State<_EverySecond> createState() => _EverySecondState();
}

class _EverySecondState extends State<_EverySecond> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      widget.onTick?.call();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
