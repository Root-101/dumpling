import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// An info icon after a text, with more about it in a popup: the pointer
/// over it opens it, and a tap on a touch screen
class AppInfoIcon extends StatelessWidget {
  final String? message;

  /// In place of [message], what the popup shows (a table, a list)
  final Widget? content;

  const AppInfoIcon(String this.message, {super.key}) : content = null;

  const AppInfoIcon.content(Widget this.content, {super.key}) : message = null;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      richMessage: content == null ? null : WidgetSpan(child: content!),
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(minutes: 1),
      preferBelow: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: app.assets.icons.actions.info.build(
            size: 15,
            color: app.colors.neutral.grey4,
          ),
        ),
      ),
    );
  }
}
