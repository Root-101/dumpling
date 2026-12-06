import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// What a template can name in braces (`{config}`), and what it writes
typedef AppPlaceholder = (String key, String help);

/// [value] with [text] where its cursor is (over what is selected), or at the
/// end of a field that was never clicked; the cursor after it.
TextEditingValue insertAtCursor(TextEditingValue value, String text) {
  final at = value.selection.isValid
      ? value.selection
      : TextSelection.collapsed(offset: value.text.length);
  return TextEditingValue(
    text: value.text.replaceRange(at.start, at.end, text),
    selection: TextSelection.collapsed(offset: at.start + text.length),
  );
}

/// The popup of the info icon of a template: [intro], what each of [items]
/// writes and [footer]
InlineSpan placeholdersInfo({
  required String intro,
  required List<AppPlaceholder> items,
  String? footer,
}) {
  final colors = app.colors;
  final mono = AppText.mono.copyWith(fontSize: 12, color: colors.brand.accent);
  return TextSpan(
    children: [
      TextSpan(text: '$intro\n'),
      for (final (key, help) in items) ...[
        TextSpan(text: '\n$key', style: mono),
        TextSpan(text: '  $help'),
      ],
      if (footer != null)
        TextSpan(
          text: '\n\n$footer',
          style: TextStyle(color: colors.text.subtle),
        ),
    ],
  );
}

/// The placeholders of a template under its field: a tap writes one where
/// the cursor of [controller] is, and its tooltip says what it writes.
class AppPlaceholderChips extends StatelessWidget {
  final List<AppPlaceholder> items;
  final TextEditingController controller;

  /// The most the field holds: a chip that would go over it adds nothing
  final int? maxLength;
  final VoidCallback onAdded;

  const AppPlaceholderChips({
    required this.items,
    required this.controller,
    required this.onAdded,
    this.maxLength,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (key, help) in items)
          Tooltip(
            message: '$help\n${app.intl.common.clickToAdd}',
            constraints: const BoxConstraints(maxWidth: 320),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                final value = insertAtCursor(controller.value, key);
                if (maxLength case final max? when value.text.length > max) {
                  return;
                }
                controller.value = value;
                onAdded();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surface.control,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  key,
                  style: AppText.mono.copyWith(
                    fontSize: 12,
                    color: colors.neutral.grey3,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
