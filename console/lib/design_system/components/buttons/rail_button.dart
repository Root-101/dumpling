import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// Square button of the rail: 44x44 and radius 10, the icon in `grey3` and,
/// when [selected], white over `purple`. With a [label] (the rail expanded) it
/// is as wide as the rail, the icon with its name. [onPressed] gets the
/// button's context, to anchor a menu to it
class RailButton extends StatelessWidget {
  static const double size = 44;

  static final BorderRadius _radius = BorderRadius.circular(10);

  final String tooltip;
  final void Function(BuildContext context)? onPressed;
  final Widget Function(Color color) icon;
  final bool selected;

  /// The name next to the icon, when the rail is expanded
  final String? label;

  const RailButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.selected = false,
    this.label,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null
        ? app.colors.neutral.grey5
        : selected
        ? app.colors.neutral.white
        : app.colors.neutral.grey3;
    final label = this.label;
    final content = label == null
        ? SizedBox.square(
            dimension: size,
            child: Center(child: icon(color)),
          )
        : SizedBox(
            height: size,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                spacing: 12,
                children: [
                  icon(color),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: app.styles.l.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
    return Tooltip(
      // with its name on screen, the tooltip would only repeat it
      message: label == null ? tooltip : '',
      child: Semantics(
        label: label == null ? null : tooltip,
        selected: selected,
        button: true,
        child: AppFocusRing(
          borderRadius: _radius,
          child: Material(
            color: selected
                ? app.colors.primary.purple
                : app.colors.neutral.transparent,
            borderRadius: _radius,
            child: InkWell(
              borderRadius: _radius,
              hoverColor: app.colors.surface.control.withValues(alpha: 0.8),
              onTap: onPressed == null ? null : () => onPressed!(context),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
