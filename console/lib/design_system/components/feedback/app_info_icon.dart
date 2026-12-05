import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// An info icon after a text, with more about it in a popup: the pointer
/// over it opens it, and a tap on a touch screen
class AppInfoIcon extends StatelessWidget {
  final String message;

  const AppInfoIcon(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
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
