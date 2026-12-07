import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:console/app_exporter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show LinearProgressIndicator, Size, TextField;
import 'package:mocktail/mocktail.dart';

import '../support/fixtures.dart';

class _MockAuth extends MockCubit<AuthState> implements AuthCubit {}

class _MockLanguage extends MockCubit<LanguageState> implements LanguageCubit {}

class _MockRepo extends Mock implements WorkspacesRepo {}

class _MockSourceRepo extends Mock implements SourcesRepo {}

class _MockDestinationRepo extends Mock implements DestinationsRepo {}

class _MockWorkspaces extends MockCubit<WorkspacesState>
    implements WorkspacesCubit {}

class _MockSources extends MockCubit<SourcesState> implements SourcesCubit {}

class _MockDestinations extends MockCubit<DestinationsState>
    implements DestinationsCubit {}

class _MockBackups extends MockCubit<BackupsState> implements BackupsCubit {}

class _MockRuns extends MockCubit<RunsState> implements RunsCubit {}

/// Follows nothing: the screens get their runs from their own cubits
class _MockLive extends MockCubit<LiveRunsState> implements LiveRunsCubit {}

/// Follows nothing; a detail asks for its checks and gets none
class _MockActivityRepo extends Mock implements ActivityRepo {}

class _MockActivity extends MockCubit<ActivityState> implements ActivityCubit {}

_MockActivity _activity() {
  final activity = _MockActivity();
  when(() => activity.state).thenReturn(const ActivityInitialState());
  when(() => activity.loadChecks(any(), any())).thenAnswer((_) async {});
  when(() => activity.load(any())).thenAnswer((_) async {});
  when(activity.reload).thenAnswer((_) async {});
  return activity;
}

/// The app as `main` runs it, at the size of a laptop screen, with the cubits
/// the router and the rail read in DI. A layout that overflows fails the test
void main() {
  final auth = _MockAuth();
  final language = _MockLanguage();
  final workspaces = _MockWorkspaces();
  final sources = _MockSources();
  final destinations = _MockDestinations();
  final runs = _MockRuns();
  final backups = _MockBackups();
  final workspaceRepo = _MockRepo();
  final authStates = StreamController<AuthState>.broadcast();

  final english = LanguageModel(
    icon: app.assets.icons.language.en,
    key: 'en',
    name: 'English',
  );

  // the warning of a long name measures it with the app's fonts
  setUpAll(loadAppFonts);

  setUpAll(() {
    whenListen(auth, authStates.stream, initialState: const AuthInitialState());
    whenListen(
      language,
      const Stream<LanguageState>.empty(),
      initialState: LanguageChangedState(
        current: english,
        allLanguages: [english],
      ),
    );
    whenListen(
      workspaces,
      const Stream<WorkspacesState>.empty(),
      initialState: WorkspacesSearchOkState(
        data: const WorkspacesData.empty()
            .withList([
              workspace(
                'production',
                name: 'Production',
                configs: 3,
                destinations: 2,
                failing: 2,
                lastRunAt: DateTime.utc(2026, 10, 20, 2, 14),
              ),
              workspace('staging', name: 'Staging'),
            ])
            .withCurrent('production'),
      ),
    );
    whenListen(
      sources,
      const Stream<SourcesState>.empty(),
      initialState: SourcesSearchOkState(
        data: const SourcesData.empty('production').withList(
          sourceTypes,
          [
            source('orders', lastCheck: check(CheckStatus.connected)),
            source('users', lastCheck: check(CheckStatus.failed)),
          ],
          [config('orders', 'bucket'), config('orders', 'bucket')],
        ),
      ),
    );
    whenListen(
      destinations,
      const Stream<DestinationsState>.empty(),
      initialState: DestinationsSearchOkState(
        data: const DestinationsData.empty('production').withList(
          destinationTypes,
          [
            destination('bucket', folders: ['orders', 'users']),
          ],
          [
            config('orders', 'bucket', folder: 'orders'),
            config('orders', 'bucket', folder: 'orders'),
          ],
        ),
      ),
    );
    whenListen(
      runs,
      const Stream<RunsState>.empty(),
      initialState: RunsSearchOkState(
        data: const RunsData.empty('production')
            .withRuns([
              run('r2', status: RunStatus.failed),
              run('r1', config: 'Hourly users'),
            ])
            .withDetail(
              run(
                'r2',
                status: RunStatus.failed,
                log: ['Checking the connection to orders-db', 'Failed: boom'],
              ),
            ),
      ),
    );
    when(() => runs.load(any())).thenAnswer((_) async {});
    whenListen(
      backups,
      const Stream<BackupsState>.empty(),
      initialState: BackupsSearchOkState(
        data: const BackupsData.empty('production').withCanvas(backupCanvas()),
      ),
    );
    when(() => backups.load(any())).thenAnswer((_) async {});
    when(() => backups.loadRecent(any())).thenAnswer((_) async {});
    // a next run already due reloads the list
    when(() => backups.reload()).thenAnswer((_) async {});
    registerFallbackValue(run('fallback'));
    when(() => runs.detail(any(), workspace: any(named: 'workspace')))
        .thenAnswer((_) async {});
    // the dialog of a URL takes the run of the log
    when(() => runs.find(any(), any())).thenAnswer(
      (i) async => runs.state.data.runs
          .where((r) => r.id == i.positionalArguments[1])
          .firstOrNull,
    );
    when(() => sources.load(any())).thenAnswer((_) async {});
    when(() => destinations.load(any())).thenAnswer((_) async {});
    when(() => workspaces.load()).thenAnswer((_) async {});
    when(() => auth.expired).thenReturn(false);
    when(() => workspaces.select(any())).thenReturn(null);
    app.di.put<AuthCubit>(auth);
    app.di.put<LanguageCubit>(language);
    app.di.put<WorkspacesCubit>(workspaces);
    app.di.put<SourcesCubit>(sources);
    app.di.put<DestinationsCubit>(destinations);
    app.di.put<RunsCubit>(runs);
    app.di.put<BackupsCubit>(backups);
    // the dialogs and drawers make their own cubit with them
    app.di.put<WorkspacesRepo>(workspaceRepo);
    registerFallbackValue(const WorkspaceFormModel(name: 'fallback'));
    registerFallbackValue(const SourceFormModel(name: 'fallback', type: 'pg'));
    registerFallbackValue(
      const DestinationFormModel(name: 'fallback', type: 's3'),
    );
    // every test of a form connects
    final sourceRepo = _MockSourceRepo();
    when(
      () => sourceRepo.testUnsaved(
        workspace: any(named: 'workspace'),
        draft: any(named: 'draft'),
        sourceId: any(named: 'sourceId'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => check(CheckStatus.connected));
    app.di.put<SourcesRepo>(sourceRepo);
    app.di.put<DestinationsRepo>(_MockDestinationRepo());
  });

  tearDownAll(authStates.close);

  /// The frames of a navigation or a dialog. Not `pumpAndSettle`: the cursor
  /// of a focused field blinks forever
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester, {ActivityCubit? activity}) async {
    tester.view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<LanguageCubit>.value(value: language),
          BlocProvider<WorkspacesCubit>.value(value: workspaces),
          BlocProvider<SourcesCubit>.value(value: sources),
          BlocProvider<DestinationsCubit>.value(value: destinations),
          BlocProvider<RunsCubit>.value(value: runs),
          BlocProvider<LiveRunsCubit>.value(value: _MockLive()),
          BlocProvider<ActivityCubit>.value(value: activity ?? _activity()),
          BlocProvider<BackupsCubit>.value(value: backups),
        ],
        child: const App(),
      ),
    );
    await settle(tester);
  }

  testWidgets('Without a session, the login asks for both fields', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(null);
    await pumpApp(tester);

    expect(find.text('Manage your database backups.'), findsOneWidget);
    expect(
      find.textContaining('DUMPLING_ADMIN_USER', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await settle(tester);
    expect(find.text('Required'), findsNWidgets(2));

    // A wrong password shows what the service said, with what to do
    authStates.add(
      AuthLoggingInErrorState(
        GlobalException(
          type: GlobalExceptionType.auth,
          message: 'Wrong username or password',
          statusCode: 401,
          errorCode: ApiErrorCode.authInvalidCredentials,
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Wrong username or password'), findsOneWidget);
    expect(find.text('Check both and try again.'), findsOneWidget);
  });

  testWidgets('The workspaces show their health, and the dialog opens', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces');
    await settle(tester);

    expect(find.text('Production'), findsOneWidget);
    expect(find.text('Current'), findsOneWidget);
    expect(find.text('2 failing'), findsOneWidget);
    expect(find.text('Last run 20/Oct 02:14 AM UTC'), findsOneWidget);
    expect(find.text('No backups yet'), findsOneWidget);
    expect(find.text('Switch & open canvas'), findsOneWidget);
    // every card as tall, one with a last run and one without
    final heights = {
      for (final e in find.byType(WorkspaceCard).evaluate())
        tester.getSize(find.byWidget(e.widget)).height,
    };
    expect(heights, hasLength(1));

    await tester.tap(
      find.text('A fresh canvas for another environment, client or project.'),
    );
    await settle(tester);
    expect(find.text('Create workspace'), findsOneWidget);
    expect(
      find.text('A new workspace starts with an empty canvas.'),
      findsOneWidget,
    );
    // the avatar beside the box of the name, not its help line (below it)
    final avatar = tester.getRect(find.byType(WorkspaceAvatar).last);
    final box = tester.getRect(find.byType(TextField).first);
    expect((avatar.top - box.top).abs(), lessThan(2));

    // created, it opens on its backups
    when(
      () => workspaceRepo.create(
        draft: any(named: 'draft'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) async => const WorkspaceModel(slug: 'qa', name: 'QA'));
    when(() => backups.load(any())).thenAnswer((_) async {});
    await tester.enterText(find.byType(TextField).first, 'QA');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Create workspace'));
    await settle(tester);
    expect(
      RouteConfig.router.routerDelegate.currentConfiguration.uri.path,
      '/workspaces/qa/backups',
    );
  });

  testWidgets('Cancel closes the import dialog, not the screen under it', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces');
    await settle(tester);

    await tester.tap(find.widgetWithText(PrimaryButton, 'Import').first);
    await settle(tester);
    expect(find.text('Import workspaces'), findsOneWidget);

    await tester.tap(find.widgetWithText(PrimaryButton, 'Cancel'));
    await settle(tester);
    expect(find.text('Import workspaces'), findsNothing);
    expect(find.text('Production'), findsOneWidget);
  });

  testWidgets('The settings of a workspace edit it and keep its defaults', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    when(
      () => workspaceRepo.update(
        slug: any(named: 'slug'),
        draft: any(named: 'draft'),
        token: any(named: 'token'),
      ),
    ).thenAnswer(
      (_) async => const WorkspaceModel(slug: 'staging', name: 'QA'),
    );
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces');
    await settle(tester);

    // the card has no Backups button nor menu: its settings
    expect(find.widgetWithText(PrimaryButton, 'Backups'), findsNothing);
    await tester.tap(find.byTooltip('Settings for Staging'));
    await settle(tester);
    expect(find.text('WORKSPACE SETTINGS'), findsOneWidget);
    expect(find.text('Defaults for new configs'), findsOneWidget);
    expect(find.text('Danger zone'), findsOneWidget);

    // the id leads the details, and Edit sits under them, not in the footer
    expect(
      tester.getCenter(find.text('Workspace ID')).dy,
      lessThan(tester.getCenter(find.text('Name')).dy),
    );
    expect(
      tester.getCenter(find.widgetWithText(PrimaryButton, 'Edit')).dy,
      lessThan(
        tester.getCenter(find.text('Applies only to this workspace')).dy,
      ),
    );

    // Edit, and a new name in the header as it is typed
    await tester.tap(find.widgetWithText(PrimaryButton, 'Edit'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'QA');
    await settle(tester);
    expect(find.text('You have unsaved changes'), findsOneWidget);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save changes'));
    await settle(tester);

    // the update sends the defaults too: the service replaces everything
    final draft =
        verify(
              () => workspaceRepo.update(
                slug: 'staging',
                draft: captureAny(named: 'draft'),
                token: any(named: 'token'),
              ),
            ).captured.single
            as WorkspaceFormModel;
    expect(draft.name, 'QA');
    expect(draft.description, 'About staging');
    expect(draft.defaults, WorkspaceSettings.fallbackDefaults);
    expect(find.text('Saved'), findsOneWidget);

    // deleting asks for the name
    await tester.tap(find.text('Danger zone'));
    await settle(tester);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Delete workspace'));
    await settle(tester);
    expect(find.text('Delete “QA”?'), findsOneWidget);
  });

  testWidgets('The notch of the rail expands it with the names and folds it', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces/production');
    await settle(tester);

    final canvas = find.widgetWithText(RailButton, 'Pipeline editor');
    expect(canvas, findsNothing);

    await tester.tap(find.byTooltip('Expand menu'));
    await settle(tester);
    expect(canvas, findsOneWidget);
    expect(find.widgetWithText(RailButton, 'Sign out'), findsOneWidget);
    // the run log is a view of the Activity, not an item of its own
    expect(find.widgetWithText(RailButton, 'Activity'), findsOneWidget);
    expect(find.widgetWithText(RailButton, 'Run log'), findsNothing);

    await tester.tap(find.byTooltip('Collapse menu'));
    await settle(tester);
    expect(canvas, findsNothing);
  });

  testWidgets('A workspace opens on its backups and becomes the current one', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces/production');
    await settle(tester);

    expect(
      RouteConfig.router.routerDelegate.currentConfiguration.uri.path,
      '/workspaces/production/backups',
    );
    verify(() => workspaces.select('production')).called(greaterThan(0));

    // the summary and the table of its backups, as in the design
    expect(find.text('Healthy'), findsOneWidget);
    expect(
      find.textContaining('last run succeeded', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Next backup in'), findsOneWidget);
    expect(find.text('Next backup'), findsOneWidget);
    expect(find.text('orders-db'), findsWidgets);
    expect(find.text('Nightly full'), findsOneWidget);
    expect(find.text('0 2 * * *'), findsOneWidget);
    // the schedule in words over its cron
    expect(find.text('Daily at 02:00'), findsOneWidget);
    // the status is a square: its label is the tooltip
    expect(find.byTooltip('Success'), findsOneWidget);
    expect(find.byTooltip('Failed'), findsOneWidget);
    expect(find.byTooltip('Paused'), findsOneWidget);
    // the config with its id, the source with its type
    expect(find.text('j1'), findsOneWidget);
    expect(find.text('PostgreSQL'), findsWidgets);
    expect(find.text('20/Oct 02:14 AM UTC'), findsOneWidget);
    expect(find.text('5.00 MB'), findsOneWidget);
    expect(find.text('pg_dump: connection refused'), findsOneWidget);
    expect(find.textContaining('Sort: '), findsOneWidget);
    verify(() => backups.load('production')).called(greaterThan(0));

    // a row opens its recent runs
    await tester.tap(find.text('Nightly full'));
    await settle(tester);
    verify(() => backups.loadRecent('j1')).called(1);
    expect(find.text('RECENT RUNS'), findsOneWidget);

    // its menu edits the config in the dialog of the canvas
    await tester.tap(find.byTooltip('More actions for orders-db').first);
    await settle(tester);
    expect(find.text('Delete backup'), findsOneWidget);
    await tester.tap(find.text('Edit config').last);
    await settle(tester);
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text('Config name'), findsOneWidget);
    // its id in a tag beside the name, above the route
    expect(find.text('j1'), findsNWidgets(2));
    expect(
      tester.getCenter(find.text('j1').last).dy,
      lessThan(tester.getCenter(find.textContaining(' → ').last).dy),
    );
  });

  testWidgets(
    'Backups loaded, then the service went away: a banner over them',
    (tester) async {
      when(() => auth.auth).thenReturn(session());
      whenListen(
        backups,
        const Stream<BackupsState>.empty(),
        initialState: BackupsSearchErrorState(
          GlobalException(type: GlobalExceptionType.offline, message: ''),
          data: const BackupsData.empty('production')
              .withCanvas(backupCanvas()),
        ),
      );
      RouteConfig.router.go('/workspaces/production/backups');
      await pumpApp(tester);
      await settle(tester);

      expect(
        find.textContaining(
          'Can’t reach the Dumpling server.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Retry now'), findsOneWidget);
      // what was loaded stays under it
      expect(find.text('Nightly full'), findsOneWidget);
    },
  );

  testWidgets('Backups whose next run is due show the reload', (tester) async {
    when(() => auth.auth).thenReturn(session());
    // the next runs of the fixture are past: reloading, their rows say so
    whenListen(
      backups,
      const Stream<BackupsState>.empty(),
      initialState: BackupsSearchingState(
        data: const BackupsData.empty('production').withCanvas(backupCanvas()),
      ),
    );
    RouteConfig.router.go('/workspaces/production/backups');
    await pumpApp(tester);
    await settle(tester);

    // the status and next run of the two scheduled rows, and the summary
    expect(find.byTooltip('Loading'), findsNWidgets(2));
    expect(find.text('Updating…'), findsNWidgets(2));
    expect(
      find.textContaining('Updating…', findRichText: true),
      findsNWidgets(3),
    );
    expect(find.text('Success'), findsNothing);
  });

  testWidgets(
    'Sources: usage, status, a locked delete, grid, detail and the form in steps',
    (tester) async {
      when(() => auth.auth).thenReturn(session());
      // straight from its URL, like a reload of the page
      RouteConfig.router.go('/workspaces/production/sources');
      await pumpApp(tester);
      await settle(tester);

      expect(find.text('orders-db'), findsOneWidget);
      expect(find.text('PostgreSQL 16'), findsNWidgets(2));
      expect(find.text('orders.internal:5432/orders'), findsOneWidget);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Unreachable'), findsOneWidget);
      verify(() => sources.load('production')).called(greaterThan(0));

      // used by 2 backups: it can't be deleted, and the menu says why
      await tester.tap(find.byTooltip('Options for orders-db'));
      await settle(tester);
      expect(
        find.text('Used by 2 backups. Remove them first.'),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      // the same sources as cards
      await tester.tap(find.byTooltip('Grid'));
      await settle(tester);
      expect(find.text('2 backups'), findsOneWidget);

      // its detail in a dialog: the backups that dump it
      await tester.tap(find.text('orders-db'));
      await settle(tester);
      expect(
        find.text('A PostgreSQL database this workspace backs up.'),
        findsOne,
      );
      expect(find.text('BACKUPS USING THIS SOURCE'), findsOneWidget);
      expect(find.text('Not run yet'), findsNWidgets(2));
      expect(find.text('Edit connection'), findsOneWidget);
      await tester.tap(find.byTooltip('Close').last);
      await settle(tester);

      // the form: name and type, connection with its test, then the summary
      await tester.tap(find.widgetWithText(PrimaryButton, 'New source'));
      await settle(tester);
      expect(find.text('Connect what you want to back up.'), findsOneWidget);
      expect(find.text('What do you want to back up?'), findsOneWidget);
      expect(find.text('Soon'), findsOneWidget);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
      await settle(tester);
      expect(find.text('Required'), findsOneWidget); // the name, first

      final name = find.ancestor(
        of: find.text('e.g. orders-db'),
        matching: find.byType(TextField),
      );
      const longName =
          'Long names are cut on the canvas: a shorter one reads better.';
      await tester.enterText(name, 'billing-database-primary');
      await settle(tester);
      expect(find.text(longName), findsOneWidget); // a warning, it goes on
      await tester.enterText(name, 'billing-db');
      await settle(tester);
      expect(find.text(longName), findsNothing);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
      await settle(tester);
      expect(find.text('billing-db'), findsOneWidget); // in the summary
      // Next waits for a test that connects
      expect(find.text('Test the connection to continue'), findsOneWidget);
      expect(find.text('Not tested yet'), findsOneWidget);
      expect(find.text('TLS'), findsOneWidget);

      await tester.tap(find.text('Connection URL').first);
      await settle(tester);
      await tester.enterText(
        find.ancestor(
          of: find.text('postgresql://user:password@host:5432/database'),
          matching: find.byType(TextField),
        ),
        'postgresql://dumpling_backup:pw@pg-billing.internal/billing',
      );
      await settle(tester);
      expect(find.text('pg-billing.internal'), findsOneWidget);
      expect(find.text('5432'), findsOneWidget);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
      await settle(tester);
      expect(find.text('Test the connection to continue'), findsOneWidget);
      await tester.ensureVisible(find.text('Test connection'));
      await tester.tap(find.text('Test connection'));
      await settle(tester);
      expect(find.text('Test the connection to continue'), findsNothing);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
      await settle(tester);
      expect(find.text('Options and save'), findsOneWidget);
      expect(find.text('pg-billing.internal:5432'), findsOneWidget);
      expect(find.text('Dump format'), findsOneWidget);
    },
  );

  testWidgets('A source opens from its URL, and leaving it closes it', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    String path() =>
        RouteConfig.router.routerDelegate.currentConfiguration.uri.path;
    const about = 'A PostgreSQL database this workspace backs up.';
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces/production/sources/orders');
    await settle(tester);
    expect(find.text(about), findsOneWidget);

    // the browser's back: the list without its dialog
    RouteConfig.router.go('/workspaces/production/sources');
    await settle(tester);
    expect(find.text(about), findsNothing);
    expect(find.text('orders-db'), findsOneWidget);

    // another id by its URL: its dialog replaces the one open
    RouteConfig.router.go('/workspaces/production/sources/orders');
    await settle(tester);
    RouteConfig.router.go('/workspaces/production/sources/users');
    await settle(tester);
    expect(find.text(about), findsOneWidget);
    RouteConfig.router.go('/workspaces/production/sources');
    await settle(tester);
    expect(find.text(about), findsNothing);

    // another screen by its URL: the dialog doesn't stay over it
    RouteConfig.router.go('/workspaces/production/sources/orders');
    await settle(tester);
    expect(find.text(about), findsOneWidget);
    RouteConfig.router.go('/workspaces/production/activity');
    await settle(tester);
    expect(find.text(about), findsNothing);

    // a dialog without a URL of its own closes with its screen too
    RouteConfig.router.go('/workspaces');
    await settle(tester);
    await tester.tap(
      find.text('A fresh canvas for another environment, client or project.'),
    );
    await settle(tester);
    expect(find.text('Create workspace'), findsOneWidget);
    RouteConfig.router.go('/workspaces/production/sources');
    await settle(tester);
    expect(find.text('Create workspace'), findsNothing);

    // an id that is not there: a notice, and the list
    RouteConfig.router.go('/workspaces/production/sources/gone');
    await settle(tester);
    expect(find.text('This page does not exist.'), findsOneWidget);
    expect(path(), '/workspaces/production/sources');
  });

  testWidgets('The Activity takes its view and its filters from the URL', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    final activity = _activity();
    await pumpApp(tester, activity: activity);
    // a link from before the Activity: the same run log, filtered
    RouteConfig.router.go(
      '/workspaces/production/runs?status=failed&source=postgres&destination=nope',
    );
    await settle(tester);
    expect(
      RouteConfig.router.routerDelegate.currentConfiguration.uri.toString(),
      '/workspaces/production/activity'
      '?status=failed&source=postgres&destination=nope',
    );
    verify(() => runs.filterStatus(RunStatus.failed)).called(greaterThan(0));
    verify(() => runs.filterSourceType('postgres')).called(greaterThan(0));
    verify(() => runs.filterDestinationType('nope')).called(greaterThan(0));

    // the events, with their filters; an unknown value is no filter
    RouteConfig.router.go(
      '/workspaces/production/activity?view=events&kind=check&by=nope&object=source',
    );
    await settle(tester);
    verify(() => activity.filterKind('check')).called(greaterThan(0));
    verify(() => activity.filterActor(null)).called(greaterThan(0));
    verify(() => activity.filterSubject('source')).called(greaterThan(0));

    // an unknown view: the run log
    RouteConfig.router.go('/workspaces/production/activity?view=nope');
    await settle(tester);
    expect(
      find.text('Production › Activity › Run log', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Hourly users'), findsOneWidget);
  });

  testWidgets('Destinations: folders open under the row, grid, detail and '
      'the form in steps', (tester) async {
    when(() => auth.auth).thenReturn(session());
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces/production/destinations');
    await settle(tester);

    expect(find.text('bucket'), findsOneWidget);
    expect(find.text('2 folders'), findsOneWidget);
    expect(find.text('s3.us-east-1.amazonaws.com'), findsOneWidget);
    expect(find.text('Not tested'), findsOneWidget);

    await tester.tap(find.byTooltip('Show the folders of bucket'));
    await settle(tester);
    expect(find.text('/orders'), findsOneWidget);
    expect(find.text('2 backups'), findsOneWidget);
    expect(find.text('Not used yet'), findsOneWidget);
    expect(find.text('Add folder'), findsOneWidget);

    // the same destination as a card
    await tester.tap(find.byTooltip('Grid'));
    await settle(tester);
    expect(find.text('Show the folders of bucket'), findsNothing);
    expect(find.text('2 backups'), findsOneWidget);

    // its detail in a dialog: who writes to each folder
    await tester.tap(find.text('bucket'));
    await settle(tester);
    expect(find.text('A bucket this workspace writes backups to.'), findsOne);
    expect(find.text('Written by'), findsOneWidget);
    expect(find.text('orders, orders'), findsOneWidget);
    expect(find.text('Edit connection'), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await settle(tester);

    // the form: name and type, then the connection, which its test checks
    await tester.tap(find.widgetWithText(PrimaryButton, 'New destination'));
    await settle(tester);
    expect(find.text('Where should backups go?'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.enterText(
      find.ancestor(
        of: find.text('e.g. bucket-backups'),
        matching: find.byType(TextField),
      ),
      'backups',
    );
    await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
    await settle(tester);
    expect(find.text('Path-style addressing'), findsOneWidget);
    expect(find.text('Test the connection to continue'), findsOneWidget);
    await tester.ensureVisible(find.text('Test connection'));
    await tester.tap(find.text('Test connection'));
    await settle(tester);
    expect(find.text('Required'), findsWidgets);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Back'));
    await settle(tester);
    expect(find.text('Where should backups go?'), findsOneWidget);

    // the root tested in step 2, each new folder in step 3
    final repo = app.di.find<DestinationsRepo>() as _MockDestinationRepo;
    final tested = <List<String>>[];
    when(
      () => repo.testUnsaved(
        workspace: any(named: 'workspace'),
        draft: any(named: 'draft'),
        destinationId: any(named: 'destinationId'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((call) async {
      tested.add((call.namedArguments[#draft] as DestinationFormModel).folders);
      return check(CheckStatus.connected);
    });
    await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
    await settle(tester);
    final fields = find.descendant(
      of: find.byType(StepsDialogTemplate),
      matching: find.byType(TextField),
    );
    for (final (index, value) in {
      0: 'https://s3.us-east-1.amazonaws.com',
      1: 'bucket',
      3: 'AKIA',
      4: 'secret',
    }.entries.map((e) => (e.key, e.value))) {
      await tester.enterText(fields.at(index), value);
    }
    await settle(tester);
    await tester.ensureVisible(find.text('Test connection'));
    await tester.tap(find.text('Test connection'));
    await settle(tester);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
    await settle(tester);
    expect(
      find.text(
        'No folders: backups go to the bucket root, already checked in step 2.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, 'daily');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Add folder'));
    await settle(tester);
    expect(find.text("1 folder hasn't been checked yet."), findsOneWidget);
    expect(find.text('Check the new folders to save'), findsOneWidget);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Check 1 folder'));
    await settle(tester);
    expect(find.text('All folders are writable.'), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsOneWidget);
    expect(tested, [
      <String>[],
      ['daily'],
    ]);
  });

  testWidgets('Activity: the events by day, and one opens with what changed', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    final repo = _MockActivityRepo();
    when(
      () => repo.list(
        workspace: 'production',
        kind: any(named: 'kind'),
        subject: any(named: 'subject'),
        limit: any(named: 'limit'),
        token: any(named: 'token'),
      ),
    ).thenAnswer(
      (_) async => [
        activityEvent('evt_2', data: null),
        activityEvent(
          'evt_1',
          kind: EventKinds.check,
          actorKind: ActorKinds.system,
          actorId: 'r1',
          actorName: 'Nightly',
          data: {
            'check': {
              'status': 'failed',
              'message': 'Connection timed out',
              'duration_ms': 60000,
              'checked_at': '2026-10-20T02:31:00.000Z',
            },
            'previous': {
              'status': 'connected',
              'server_version': '16.4',
              'duration_ms': 200,
              'checked_at': '2026-10-19T02:30:00.000Z',
            },
          },
        ),
      ],
    );
    when(
      () => repo.events(
        workspace: any(named: 'workspace'),
        token: any(named: 'token'),
      ),
    ).thenAnswer((_) => const Stream.empty());
    final activity = ActivityCubit(auth: auth, repo: repo);
    addTearDown(activity.close);
    await pumpApp(tester, activity: activity);
    RouteConfig.router.go('/workspaces/production/backups');
    await settle(tester);
    // from the rail: the run log first, then the events by the switch
    await tester.tap(find.byTooltip('Activity'));
    await settle(tester);
    expect(find.text('Hourly users'), findsOneWidget);
    await tester.tap(find.text('Events'));
    await settle(tester);
    expect(
      RouteConfig.router.routerDelegate.currentConfiguration.uri.query,
      'view=events',
    );
    expect(
      find.text('Production › Activity › Events', findRichText: true),
      findsOneWidget,
    );

    expect(find.text('Source updated'), findsOneWidget);
    expect(find.text('Host, Password'), findsOneWidget);
    expect(find.text('Connection check failed'), findsOneWidget);
    expect(find.text('Before the run of Nightly'), findsOneWidget);
    expect(find.text('1 change · 1 failure'), findsOneWidget);
    expect(find.text('Activity is kept 90 days, unless KEEP_ACTIVITY_FOR says otherwise.'), findsOneWidget);

    await tester.tap(find.text('View').first);
    await settle(tester);
    expect(find.text('WHAT CHANGED'), findsOneWidget);
    expect(find.text('a.internal'), findsOneWidget);
    expect(find.text('b.internal'), findsOneWidget);
    expect(find.text('Hidden'), findsOneWidget);
    expect(find.text('Changed'), findsOneWidget);
    expect(find.text('Open source'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await settle(tester);

    await tester.tap(find.text('View').last);
    await settle(tester);
    expect(find.text('PREVIOUS CHECK'), findsOneWidget);
    expect(find.text('View run'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await settle(tester);
  });

  testWidgets('Run log: the runs by day, and a run opens in a dialog', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces/production/activity');
    await settle(tester);

    expect(find.text('Hourly users'), findsOneWidget);
    expect(find.textContaining('Tue 20 Oct (UTC)'), findsOneWidget);
    expect(find.text('1 succeeded · 1 failed'), findsOneWidget);
    expect(find.text('5.00 MB in 3 min 5 s'), findsOneWidget);
    expect(find.text('pg_dump: connection refused'), findsOneWidget);
    expect(find.text('By schedule'), findsNWidgets(2));
    verify(() => runs.load('production')).called(greaterThan(0));

    await tester.tap(find.text('View run').first);
    await settle(tester);
    verify(() => runs.detail(any(), workspace: any(named: 'workspace')))
        .called(1);
    expect(find.text('The backup failed'), findsOneWidget);
    expect(find.text('Connect to orders-db'), findsOneWidget);
    expect(find.text('Skipped'), findsOneWidget);
    expect(
      find.textContaining('Failed: boom', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Copy log'), findsOneWidget);
    // a failed run: Edit config, Close and Retry now under it
    expect(find.text('Edit config'), findsOneWidget);
    expect(find.text('Retry now'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await settle(tester);
    expect(find.text('The backup failed'), findsNothing);
  });

  testWidgets('A run in progress shows how far it is, and its log', (
    tester,
  ) async {
    when(() => auth.auth).thenReturn(session());
    final live = run(
      'r9',
      config: 'Live one',
      status: RunStatus.running,
      size: 126 * 1024 * 1024,
      expected: 200 * 1024 * 1024,
      log: ['Dumping into bucket'],
    );
    final loaded = runs.state;
    whenListen(
      runs,
      const Stream<RunsState>.empty(),
      initialState: RunsFollowedState(live, data: loaded.data.withLive(live)),
    );
    addTearDown(
      () => whenListen(
        runs,
        const Stream<RunsState>.empty(),
        initialState: loaded,
      ),
    );
    await pumpApp(tester);
    RouteConfig.router.go('/workspaces/production/activity/r9');
    await settle(tester);

    // in its row and in its dialog
    expect(
      find.text('In progress · ~63 % · 126.00 MB so far'),
      findsNWidgets(2),
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.63,
    );
    expect(
      find.textContaining('Dumping into bucket', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Run again closes the run, and it stays closed', (tester) async {
    when(() => auth.auth).thenReturn(session());
    final states = StreamController<RunsState>.broadcast();
    addTearDown(states.close);
    final loaded = runs.state;
    whenListen(runs, states.stream, initialState: loaded);
    when(() => runs.runAgain(any(), workspace: any(named: 'workspace')))
        .thenAnswer((_) async {
          // the action and the search after it, while the URL still names
          // the run
          states
            ..add(RunsRunningAgainState(run('r2'), data: loaded.data))
            ..add(RunsSearchingState(data: loaded.data))
            ..add(RunsSearchOkState(data: loaded.data));
          return true;
        });
    await pumpApp(tester);
    // a link to a run from before the Activity
    RouteConfig.router.go('/workspaces/production/runs/r2');
    await settle(tester);
    expect(
      RouteConfig.router.routerDelegate.currentConfiguration.uri.path,
      '/workspaces/production/activity/r2',
    );
    expect(find.text('The backup failed'), findsOneWidget);

    await tester.tap(find.text('Retry now'));
    await settle(tester);
    expect(find.text('The backup failed'), findsNothing);
  });

  // last: its loading states stay on the shared mocks
  testWidgets('Every screen loads as a skeleton of itself', (tester) async {
    when(() => auth.auth).thenReturn(session());
    whenListen(
      sources,
      const Stream<SourcesState>.empty(),
      initialState: const SourcesSearchingState(
        data: SourcesData.empty('production'),
      ),
    );
    whenListen(
      destinations,
      const Stream<DestinationsState>.empty(),
      initialState: const DestinationsSearchingState(
        data: DestinationsData.empty('production'),
      ),
    );
    whenListen(
      runs,
      const Stream<RunsState>.empty(),
      initialState: const RunsSearchingState(
        data: RunsData.empty('production'),
      ),
    );
    whenListen(
      backups,
      const Stream<BackupsState>.empty(),
      initialState: const BackupsSearchingState(
        data: BackupsData.empty('production'),
      ),
    );
    await pumpApp(tester);
    // the workspaces last: the rest need them loaded
    // the mocked activity never loads
    for (final section in [
      'backups',
      'sources',
      'destinations',
      'activity',
      'activity?view=events',
    ]) {
      RouteConfig.router.go('/workspaces/production/$section');
      await settle(tester);
      expect(find.byType(AppShimmer), findsWidgets, reason: section);
    }
    whenListen(
      workspaces,
      const Stream<WorkspacesState>.empty(),
      initialState: const WorkspacesSearchingState(
        data: WorkspacesData.empty(),
      ),
    );
    RouteConfig.router.go('/workspaces');
    await settle(tester);
    expect(find.byType(AppShimmer), findsOneWidget);
  });
}
