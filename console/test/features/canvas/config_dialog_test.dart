import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  const cron = '0 2 * * *';

  BackupConfig? saved;

  Future<void> pumpDialog(
    WidgetTester tester, {
    bool enabled = true,
    int? keepLast,
    CheckPermission? canDelete,
    Future<int?> Function(int? keepLast, int? keepDays)? nextDeletes,
  }) async {
    saved = null;
    tester.view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: AppTheme.dark,
        home: const Scaffold(),
      ),
    );
    ConfigDialog.navigator.open(
      config: BackupConfig(
        id: 'cfg_nightly',
        sourceId: 'orders',
        destinationId: 'bucket',
        folderId: null,
        pos: Offset.zero,
        name: 'Nightly',
        schedule: cron,
        compression: 'gzip',
        objectKey: '{db}/{run_id}',
        enabled: enabled,
        keepLast: keepLast,
      ),
      source: sourceNode('orders'),
      destination: DestinationNode(
        id: 'bucket',
        name: 'bucket',
        type: DestinationTypes.s3,
        settings: const {'bucket': 'bucket'},
        canDelete: canDelete,
      ),
      nextDeletes: nextDeletes,
      onSave: (config) async {
        saved = config;
        return null;
      },
    );
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
    await tester.pumpAndSettle();
  }

  testWidgets('A disabled config says so instead of its cron', (tester) async {
    await pumpDialog(tester, enabled: false);

    await next(tester); // Output
    expect(find.text('Disabled'), findsOneWidget);
    expect(find.textContaining(cron), findsNothing);

    await next(tester); // Advanced
    await next(tester); // Review
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Disabled'), findsOneWidget);
    expect(find.text('Frequency'), findsNothing);
    expect(find.text(cron), findsNothing);
  });

  testWidgets('An enabled config shows its frequency and cron', (tester) async {
    await pumpDialog(tester, enabled: true);

    await next(tester); // Output
    expect(find.text('Disabled'), findsNothing);
    expect(find.textContaining(cron), findsOneWidget);

    await next(tester); // Advanced
    await next(tester); // Review
    expect(find.text('Frequency'), findsOneWidget);
    expect(find.text(cron), findsOneWidget);
    expect(find.text('Disabled'), findsNothing);
    // without a retention the review says so
    expect(find.text('3 · ADVANCED'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets(
    'The retention is off until its switch, then keeps what is typed',
    (tester) async {
      await pumpDialog(tester, canDelete: CheckPermission.allowed);
      await next(tester);
      await next(tester); // Advanced
      expect(find.textContaining('Advanced settings:'), findsOneWidget);
      expect(find.text('Off: every backup is kept'), findsOneWidget);
      expect(find.text('Keep the last'), findsNothing);

      await tester.tap(find.text('Retention'));
      await tester.pumpAndSettle();
      // a first time on starts from a usual one
      expect(find.widgetWithText(TextField, '7'), findsOneWidget);
      expect(find.widgetWithText(TextField, '30'), findsOneWidget);
      // the destination can delete: no warning
      expect(find.textContaining('delete objects'), findsNothing);

      // an empty rule doesn't count, and 0 is not a rule
      await tester.enterText(find.widgetWithText(TextField, '30'), '');
      await tester.enterText(find.widgetWithText(TextField, '7'), '0');
      await tester.pumpAndSettle();
      expect(find.text('A whole number, 1 or more'), findsOneWidget);
      expect(
        tester
            .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Next'))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.widgetWithText(TextField, '0'), '14');
      await tester.pumpAndSettle();

      await next(tester); // Review
      expect(find.text('Last 14 backups'), findsOneWidget);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Save changes'));
      await tester.pumpAndSettle();
      expect((saved!.keepLast, saved!.keepDays), (14, null));
    },
  );

  testWidgets('Turning the retention off saves none', (tester) async {
    await pumpDialog(tester, keepLast: 7);
    await next(tester);
    await next(tester);
    expect(find.widgetWithText(TextField, '7'), findsOneWidget);
    await tester.tap(find.text('Retention'));
    await tester.pumpAndSettle();
    await next(tester);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(saved!.hasRetention, isFalse);
  });

  testWidgets('It warns when the destination cannot delete', (tester) async {
    await pumpDialog(tester, keepLast: 7, canDelete: CheckPermission.denied);
    await next(tester);
    await next(tester);
    expect(find.textContaining("bucket can't delete objects"), findsOneWidget);
  });

  testWidgets('It says when the destination was never tested for it', (
    tester,
  ) async {
    await pumpDialog(tester, keepLast: 7);
    await next(tester);
    await next(tester);
    expect(
      find.textContaining("It isn't known yet if bucket can delete objects"),
      findsOneWidget,
    );
  });

  testWidgets('It says how many backups the next run deletes', (tester) async {
    final asked = <(int?, int?)>[];
    await pumpDialog(
      tester,
      keepLast: 7,
      canDelete: CheckPermission.allowed,
      nextDeletes: (last, days) async {
        asked.add((last, days));
        return last == 2 ? 5 : 0;
      },
    );
    await next(tester);
    await next(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('The next backup deletes'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, '7'), '2');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('The next backup deletes 5 backups.'), findsOneWidget);
    expect(asked, [(7, null), (2, null)]);
  });

  testWidgets('A placeholder chip writes it in the object key', (tester) async {
    await pumpDialog(tester);
    await next(tester); // Output
    expect(
      find.byTooltip(
        ['Name of the database backed up', 'Click to add'].join('\n'),
      ),
      findsOneWidget,
    );
    // the cursor after {db}
    final field = find.widgetWithText(TextField, '{db}/{run_id}');
    tester.widget<TextField>(field).controller!.selection =
        const TextSelection.collapsed(offset: 4);
    await tester.tap(find.text('{yyyy}'));
    await tester.pumpAndSettle();
    await next(tester); // Advanced
    await next(tester); // Review
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(saved!.objectKey, '{db}{yyyy}/{run_id}');
  });

  test('A config says its retention in short and in full', () {
    BackupConfig config({int? last, int? days}) => BackupConfig(
      id: 'c',
      sourceId: null,
      destinationId: null,
      folderId: null,
      pos: Offset.zero,
      name: 'c',
      keepLast: last,
      keepDays: days,
    );
    expect(config().retentionShort, isNull);
    expect(config().retentionLabel, 'Off');
    expect(config(last: 7, days: 30).retentionShort, '7 · 30 d');
    expect(
      config(last: 7, days: 30).retentionLabel,
      'Last 7 backups · 30 days',
    );
    expect(config(days: 14).retentionShort, '14 d');
    // back to none through copyWith
    expect(
      config(last: 7).copyWith(keepLast: () => null).hasRetention,
      isFalse,
    );
  });
}
