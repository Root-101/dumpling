import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The views of the Activity, in `?view=`: [runs] (the default, no
/// parameter) or [events]
enum ActivityView {
  runs,
  events;

  /// An unknown or missing value: [runs]
  static ActivityView of(String? value) => value == events.name ? events : runs;

  /// The query that opens it: [runs] needs none
  Map<String, String> get query =>
      this == runs ? const {} : {ActivityScreen.viewParam: name};
}

class ActivityScreenNavigator extends SectionNavigator {
  @override
  String get name => RouteNames.activity;

  @override
  String get itemName => RouteNames.run;

  @override
  Widget builder(BuildContext context, GoRouterState state) {
    final query = {...state.uri.queryParameters};
    final view = ActivityView.of(query.remove(ActivityScreen.viewParam));
    final workspace = state.pathParameters[RouteNames.slugParam]!;
    return switch (view) {
      ActivityView.runs => RunsScreen(
        workspace: workspace,
        openId: state.pathParameters[RouteNames.idParam],
        filters: query,
      ),
      ActivityView.events => EventsScreen(workspace: workspace, filters: query),
    };
  }
}

/// The Activity of a workspace: its runs (`activity`, the run log) or its
/// events (`activity?view=events`), one screen with a switch in its header.
/// A run opens over the run log (`activity/{id}`)
abstract final class ActivityScreen {
  static final ActivityScreenNavigator navigator = ActivityScreenNavigator();

  static const String viewParam = 'view';

  /// The run log before the Activity had it (`runs`, `runs/{id}`): links
  /// saved or shared then open the same place
  static List<RouteBase> oldRoutes() {
    String to(GoRouterState state, [String? id]) => Uri(
      path: [
        '/workspaces',
        state.pathParameters[RouteNames.slugParam],
        RouteNames.activity,
        ?id,
      ].join('/'),
      queryParameters: state.uri.queryParameters.isEmpty
          ? null
          : state.uri.queryParameters,
    ).toString();
    return [
      GoRoute(path: RouteNames.runs, redirect: (_, state) => to(state)),
      GoRoute(
        path: '${RouteNames.runs}/:${RouteNames.idParam}',
        redirect: (_, state) =>
            to(state, state.pathParameters[RouteNames.idParam]),
      ),
    ];
  }
}

/// The top of both views: `Workspace › Activity › the view`, what it
/// shows, the refresh and the switch between them
class ActivityHeader extends StatelessWidget {
  final String workspace;
  final ActivityView view;
  final String description;
  final VoidCallback onRefresh;
  final bool refreshing;

  const ActivityHeader({
    required this.workspace,
    required this.view,
    required this.description,
    required this.onRefresh,
    required this.refreshing,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = app.intl.activity;
    final workspaceName = context.select<WorkspacesCubit, String>(
      (c) => c.state.data.current?.name ?? workspace,
    );
    return PageHeader(
      title: switch (view) {
        ActivityView.runs => app.intl.runs.title,
        ActivityView.events => t.viewEvents,
      },
      workspace: workspaceName,
      section: t.title,
      description: description,
      actions: [
        AppRefreshButton(onPressed: onRefresh, loading: refreshing),
        SizedBox(
          width: 280,
          child: AppSegmented<ActivityView>(
            large: true,
            values: ActivityView.values,
            labelOf: (v) => switch (v) {
              ActivityView.runs => t.viewRuns,
              ActivityView.events => t.viewEvents,
            },
            value: view,
            // a view opens without the filters of the other one
            onChanged: (v) => v == view
                ? null
                : ActivityScreen.navigator.go(
                    workspace: workspace,
                    query: v.query,
                  ),
          ),
        ),
      ],
    );
  }
}
