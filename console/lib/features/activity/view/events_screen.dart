import 'package:flutter/foundation.dart';
import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The events view of the Activity: what changed and who changed it, the
/// connection checks, the alerts sent and what retentions deleted, newest
/// first, grouped by day (UTC). New events come on their own; an event opens
/// in a dialog
class EventsScreen extends StatefulWidget {
  final String workspace;

  /// The filters of the URL: `?kind=check&by=admin&object=source`
  final Map<String, String> filters;

  const EventsScreen({
    required this.workspace,
    this.filters = const {},
    super.key,
  });

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  late final ActivityCubit cubit;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    cubit = context.read<ActivityCubit>();
    _load();
  }

  @override
  void didUpdateWidget(covariant EventsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) {
      _load();
    } else if (!mapEquals(oldWidget.filters, widget.filters)) {
      _applyFilters();
    }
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
    _applyFilters();
  }

  void _clearFilters() {
    _searchController.clear();
    cubit.clearFilters();
    _go(const {});
  }

  static const String _kind = 'kind';
  static const String _by = 'by';
  static const String _object = 'object';

  /// The URL has the filters, so the events can be reloaded or shared
  /// filtered
  void _filter(String key, String? value) => _go(
    {...widget.filters}
      ..remove(key)
      ..addAll({key: ?value}),
  );

  void _go(Map<String, String> filters) => ActivityScreen.navigator.go(
    workspace: widget.workspace,
    query: {...filters, ...ActivityView.events.query},
  );

  /// An unknown value is no filter
  void _applyFilters() {
    final f = widget.filters;
    String? known(String key, Set<String> values) =>
        values.contains(f[key]) ? f[key] : null;
    cubit
      ..filterKind(known(_kind, EventKinds.filters))
      ..filterActor(known(_by, ActorKinds.filters))
      ..filterSubject(known(_object, SubjectTypes.filters));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: app.colors.primary.background2,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActivityHeader(
            workspace: widget.workspace,
            view: ActivityView.events,
            description: app.intl.activity.description,
            onRefresh: cubit.reload,
            refreshing: context.select<ActivityCubit, bool>(
              (c) => c.state is ActivitySearchingState && c.state.data.loaded,
            ),
          ),
          Expanded(
            child: PagePanel(
              child: BlocBuilder<ActivityCubit, ActivityState>(
                builder: (context, state) {
                  if (!state.data.loaded ||
                      state.data.workspace != widget.workspace) {
                    return state is ActivitySearchErrorState
                        ? ErrorPage.of(state.exception, onRetry: cubit.reload)
                        : _buildSkeleton();
                  }
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: app.dimensions.padding.xxl,
                      vertical: app.dimensions.padding.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [Flexible(child: _buildList(state.data))],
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

  Widget _buildList(ActivityData data) {
    final t = app.intl.activity;
    final colors = app.colors;
    final divider = BorderSide(
      color: colors.neutral.white.withValues(alpha: 0.06),
    );
    final placeholder = data.events.isEmpty
        ? AppTablePlaceholder(
            title: t.emptyTitle,
            description: t.emptyDescription,
          )
        : data.visible.isEmpty
        ? AppTablePlaceholder(
            title: app.intl.common.noMatches,
            action: app.intl.common.clearSearch,
            onPressed: _clearFilters,
          )
        : null;
    final note = app.styles.s.copyWith(color: colors.neutral.grey4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: _panel(
            Row(
              children: [
                Expanded(
                  child: AppTextSearchField(
                    controller: _searchController,
                    hint: t.search,
                    // filters the events already loaded: no wait
                    delay: 0,
                    onSearch: cubit.search,
                  ),
                ),
                app.dimensions.padding.sm.gap(),
                _buildFilter(data),
              ],
            ),
            [
              for (final (day, events) in byDay(data.visible)) ...[
                _DayHeader(day: day, events: events, divider: divider),
                for (final event in events)
                  _EventRow(
                    event: event,
                    divider: divider,
                    workspace: widget.workspace,
                  ),
              ],
              ?placeholder,
              // the service sends the 200 newest
              if (data.events.length >= 200)
                Padding(
                  padding: EdgeInsets.all(app.dimensions.padding.l),
                  child: Text(t.newestOnly, style: note),
                ),
            ],
          ),
        ),
        if (data.events.isNotEmpty) ...[
          app.dimensions.padding.m.gap(),
          Text(t.kept, textAlign: TextAlign.center, style: note),
        ],
      ],
    );
  }

  /// The list's box: [toolbar] on top, then [children], which scroll under it
  Widget _panel(Widget toolbar, List<Widget> children, {bool fill = true}) {
    final colors = app.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.primary.background2,
        borderRadius: app.dimensions.border.borderRadius.m,
        border: Border.all(color: colors.neutral.grey5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: app.dimensions.padding.m,
              vertical: app.dimensions.padding.sm,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colors.neutral.grey5.withValues(alpha: 0.6),
                ),
              ),
            ),
            child: toolbar,
          ),
          if (fill)
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            )
          else
            ...children,
        ],
      ),
    );
  }

  /// While they load: two days of events, in blocks
  Widget _buildSkeleton() {
    final divider = BorderSide(
      color: app.colors.neutral.white.withValues(alpha: 0.06),
    );
    Widget row(double f) => Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: divider)),
      child: Row(
        children: [
          const AppSkeleton(width: 34, height: 34, radius: 17),
          14.gap(),
          Expanded(child: AppSkeleton.lines(f, 0.38)),
          14.gap(),
          SizedBox(width: 170, child: AppSkeleton.lines(0.5, 0.7)),
          SizedBox(width: 170, child: AppSkeleton.lines(0.7, 0.56)),
          const SizedBox(
            width: 70,
            child: Align(
              alignment: Alignment.centerRight,
              child: AppSkeleton(width: 34, height: 12, dim: true),
            ),
          ),
        ],
      ),
    );
    Widget day(double w) => Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: app.colors.primary.backgroundForm,
      child: Row(
        spacing: 10,
        children: [
          AppSkeleton(width: w, height: 10),
          const AppSkeleton(width: 70, height: 10, dim: true),
        ],
      ),
    );
    return AppShimmer(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: app.dimensions.padding.xxl,
          vertical: app.dimensions.padding.xl,
        ),
        child: _panel(AppSkeleton.toolbar(const [96]), [
          day(150),
          for (final f in const [0.62, 0.48, 0.7, 0.55]) row(f),
          day(170),
          for (final f in const [0.66, 0.5, 0.58]) row(f),
        ], fill: false),
      ),
    );
  }

  /// The events (newest first) by the UTC day they happened
  static List<(DateTime, List<ActivityEvent>)> byDay(
    List<ActivityEvent> events,
  ) {
    final days = <(DateTime, List<ActivityEvent>)>[];
    for (final event in events) {
      final at = event.createdAt.toUtc();
      final day = DateTime.utc(at.year, at.month, at.day);
      if (days.isEmpty || days.last.$1 != day) days.add((day, []));
      days.last.$2.add(event);
    }
    return days;
  }

  Widget _buildFilter(ActivityData data) {
    final t = app.intl.activity;
    final events = data.events;
    AppFilterGroup group(
      String title,
      String? selected,
      String Function(ActivityEvent) of,
      void Function(String?) pick,
      List<(String, String)> options,
    ) => AppFilterGroup(
      title: title,
      options: [
        AppFilterOption(
          label: app.intl.common.all,
          selected: selected == null,
          count: events.length,
          onTap: () => pick(null),
        ),
        for (final (value, label) in options)
          AppFilterOption(
            label: label,
            selected: selected == value,
            count: events.where((e) => of(e) == value).length,
            onTap: () => pick(value),
          ),
      ],
    );
    return AppFilterButton(
      activeCount: data.activeFilters,
      onClear: _clearFilters,
      note: t.shownOf(shown: data.visible.length, total: events.length),
      groups: [
        group(t.kind, data.kind, (e) => e.kind, (v) => _filter(_kind, v), [
          (EventKinds.change, t.kindChanges),
          (EventKinds.check, t.kindChecks),
          (EventKinds.alert, t.kindAlerts),
          (EventKinds.retention, t.kindRetention),
        ]),
        group(t.who, data.actor, (e) => e.actorKind, (v) => _filter(_by, v), [
          (ActorKinds.admin, t.admin),
          (ActorKinds.key, t.apiKeys),
          (ActorKinds.system, t.dumpling),
        ]),
        group(
          t.object,
          data.subject,
          (e) => e.subjectType,
          (v) => _filter(_object, v),
          [
            (SubjectTypes.source, t.sources),
            (SubjectTypes.destination, t.destinations),
            (SubjectTypes.config, t.configs),
            (SubjectTypes.alert, t.alerts),
            (SubjectTypes.apiKey, t.apiKeys),
            (SubjectTypes.workspace, t.workspace),
          ],
        ),
      ],
    );
  }
}

/// A day of the activity: its date (today, yesterday), its changes and its
/// failures
class _DayHeader extends StatelessWidget {
  final DateTime day;
  final List<ActivityEvent> events;
  final BorderSide divider;

  const _DayHeader({
    required this.day,
    required this.events,
    required this.divider,
  });

  @override
  Widget build(BuildContext context) {
    final t = app.intl.runs;
    final colors = app.colors;
    final now = app.clock.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final date = app.dateFormatter.day.format(day);
    final title = switch (today.difference(day).inDays) {
      0 => t.today(date: date),
      1 => t.yesterday(date: date),
      _ => t.day(date: date),
    };
    final changes = events.where((e) => e.kind == EventKinds.change).length;
    final failures = events.where((e) => e.failed).length;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colors.primary.backgroundForm,
        border: Border(bottom: divider),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: app.styles.s.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.neutral.grey2,
            ),
          ),
          10.gap(),
          Expanded(
            child: Text(
              [
                if (changes > 0) app.intl.activity.changes(n: changes),
                if (failures > 0) app.intl.activity.failures(n: failures),
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: app.styles.s.copyWith(color: colors.neutral.grey3),
            ),
          ),
        ],
      ),
    );
  }
}

/// The round icon of an event, in the color of its kind and result
class EventIcon extends StatelessWidget {
  final ActivityEvent event;
  final double size;

  const EventIcon(this.event, {this.size = 34, super.key});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = EventLook.iconOf(event);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: icon.build(size: size * 0.47, color: color),
    );
  }
}

/// An event: its icon, what happened and to what, a line about it; who did
/// it, when, and the button that opens it
class _EventRow extends StatelessWidget {
  final ActivityEvent event;
  final BorderSide divider;
  final String workspace;

  const _EventRow({
    required this.event,
    required this.divider,
    required this.workspace,
  });

  @override
  Widget build(BuildContext context) {
    final t = app.intl.activity;
    final colors = app.colors;
    final detail = EventLook.detail(event);
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: event.isNew
            ? colors.primary.primaryFaded.withValues(alpha: 0.08)
            : null,
        border: Border(bottom: divider),
      ),
      child: Row(
        children: [
          EventIcon(event),
          14.gap(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        EventLook.title(event),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    8.gap(),
                    Flexible(
                      flex: 2,
                      child: Text(
                        event.subjectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.mono.copyWith(
                          fontSize: 12,
                          color: colors.neutral.grey3,
                        ),
                      ),
                    ),
                    if (event.isNew) ...[8.gap(), const _NewTag()],
                  ],
                ),
                if (detail.isNotEmpty) ...[
                  2.gap(),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: app.styles.s.copyWith(
                      color: event.failed
                          ? colors.status.error
                          : colors.neutral.grey4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          14.gap(),
          SizedBox(
            width: 190,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  EventLook.who(event),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: app.styles.s.copyWith(color: colors.neutral.grey2),
                ),
                Text(
                  EventLook.whoSub(event),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: app.styles.xs.copyWith(color: colors.neutral.grey4),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 170,
            child: AppDateTime(
              time: event.createdAt,
              style: app.styles.m.copyWith(
                color: colors.neutral.grey3,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 70,
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                // under the pointer only bold: no background, the same color
                style: ButtonStyle(
                  overlayColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  foregroundColor: WidgetStatePropertyAll(
                    colors.primary.primaryFaded,
                  ),
                  textStyle: WidgetStateProperty.resolveWith(
                    (states) => app.styles.m.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: colors.primary.primaryFaded,
                      fontWeight:
                          states.contains(WidgetState.hovered) ||
                              states.contains(WidgetState.focused)
                          ? FontWeight.w700
                          : null,
                    ),
                  ),
                ),
                onPressed: () =>
                    EventDialog.navigator.open(event, workspace: workspace),
                child: Text(t.view),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewTag extends StatelessWidget {
  const _NewTag();

  @override
  Widget build(BuildContext context) {
    final color = app.colors.primary.primaryFaded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        app.intl.activity.newTag,
        style: app.styles.xs.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
