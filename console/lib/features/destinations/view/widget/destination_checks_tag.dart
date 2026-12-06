import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// Next to the status of a destination that connected: how many of the three
/// checks of its last test passed (*2/3*), and which on hover. Nothing for
/// one not tested, not reachable or tested before the checks existed
class DestinationChecksTag extends StatelessWidget {
  final ConnectionCheckModel? check;

  const DestinationChecksTag(this.check, {super.key});

  @override
  Widget build(BuildContext context) {
    final check = this.check;
    if (check?.status != CheckStatus.connected ||
        !DestinationPermissions.has(check)) {
      return const SizedBox.shrink();
    }
    final t = app.intl.destinations.perms;
    final colors = app.colors;
    final checks = DestinationPermissions.checks(check, testing: false);
    final passed = checks.where((c) => c.state == TestCheckState.ok).length;
    final denied = checks.any((c) => c.state == TestCheckState.failed);
    // red when one is denied, green with all three, grey while one waits
    final color = denied
        ? colors.status.error
        : passed == checks.length
        ? colors.status.success
        : null;
    return Tooltip(
      message: [
        for (final c in checks)
          '${c.label}: ${switch (c.state) {
            TestCheckState.ok => t.allowed,
            TestCheckState.failed => t.denied,
            _ => t.readLater,
          }}',
      ].join('\n'),
      child: Container(
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color?.withValues(alpha: 0.14) ?? colors.surface.control,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          '$passed/${checks.length}',
          style: app.styles.xs.copyWith(
            fontWeight: FontWeight.w600,
            color: color ?? colors.text.secondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
