import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// Next to the schedule of a config with a retention: `7 · 30 d`, and on
/// hover the rule in full. Nothing without one
class RetentionMark extends StatelessWidget {
  final BackupConfig config;
  final double iconSize;

  const RetentionMark(this.config, {this.iconSize = 12, super.key});

  @override
  Widget build(BuildContext context) {
    final short = config.retentionShort;
    if (short == null) return const SizedBox.shrink();
    final color = app.colors.text.secondary;
    return Tooltip(
      message: app.intl.canvas.inspector.retentionTooltip(
        summary: config.retentionLabel,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          app.assets.icons.nodes.retention.build(size: iconSize, color: color),
          Text(short, style: app.styles.xs.copyWith(color: color)),
        ],
      ),
    );
  }
}
