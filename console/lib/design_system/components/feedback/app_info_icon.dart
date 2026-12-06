import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// An info icon after a text, with more about it in a popup: the pointer
/// over it opens it, and a tap on a touch screen
class AppInfoIcon extends StatelessWidget {
  final String? message;

  /// In place of [message], a popup with more than one style
  final InlineSpan? richMessage;

  const AppInfoIcon(String this.message, {super.key}) : richMessage = null;

  const AppInfoIcon.rich(InlineSpan this.richMessage, {super.key})
    : message = null;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      richMessage: richMessage,
      constraints: richMessage == null
          ? null
          : const BoxConstraints(maxWidth: 380),
      padding: richMessage == null ? null : const EdgeInsets.all(12),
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
