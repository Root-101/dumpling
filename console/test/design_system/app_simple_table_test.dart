import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget table(int rows) => MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: AppSimpleTable(
              fill: true,
              toolbar: const Text('Search'),
              columns: const [AppTableColumn('Name')],
              rows: [
                for (var i = 0; i < rows; i++) AppTableRow([Text('row $i')]),
              ],
              hint: 'Showing all',
            ),
          ),
        ],
      ),
    ),
  );

  testWidgets('A table that fills scrolls its rows, not what is around them', (
    tester,
  ) async {
    await tester.pumpWidget(table(40));
    final toolbar = tester.getTopLeft(find.text('Search'));
    final title = tester.getTopLeft(find.text('Name'));
    final hint = tester.getTopLeft(find.text('Showing all'));
    final first = tester.getTopLeft(find.text('row 0'));
    // the hint is inside the screen: the table is no taller than it
    expect(hint.dy, lessThan(600));

    await tester.drag(find.text('row 3'), const Offset(0, -200));
    await tester.pump();

    expect(tester.getTopLeft(find.text('row 0')).dy, first.dy - 200);
    expect(tester.getTopLeft(find.text('Search')), toolbar);
    expect(tester.getTopLeft(find.text('Name')), title);
    expect(tester.getTopLeft(find.text('Showing all')), hint);
  });

  testWidgets('With a few rows it is only as tall as them', (tester) async {
    await tester.pumpWidget(table(2));
    expect(tester.getSize(find.byType(AppSimpleTable)).height, lessThan(300));
  });
}
