import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('A segmented control beside a field is as tall as its box', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    // a phone and a desktop, where the field is shorter
    for (final density in [VisualDensity.standard, VisualDensity.compact]) {
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          theme: AppTheme.dark.copyWith(visualDensity: density),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  AppFormInput(controller: controller),
                  AppSegmented<String>(
                    values: const ['a', 'b'],
                    labelOf: (value) => value,
                    value: 'a',
                    onChanged: (_) {},
                    height: AppFormInput.boxHeight(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // the box is the text field and its border
      final box = tester.getSize(find.byType(TextField)).height + 2;
      expect(tester.getSize(find.byType(AppSegmented<String>)).height, box);
    }
  });
}
