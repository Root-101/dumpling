import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// How one check of a test went
enum TestCheckState { pending, running, ok, failed }

/// One thing a test checks, under its result: *Write · starts and aborts…*
typedef TestCheck = ({String label, String detail, TestCheckState state});

/// The *Test connection* box at the end of a form: what the last test of the
/// form found, and the button that runs it (always in the service)
class ConnectionTestBanner extends StatelessWidget {
  final ConnectionCheckModel? check;
  final bool testing;
  final VoidCallback onTest;

  /// Before the first test: what the test does
  final String idleSub;

  /// After a test that connected: what it found
  final String Function(ConnectionCheckModel check) connectedSub;

  /// What the test checks, one line each under its result (a destination)
  final List<TestCheck> checks;

  const ConnectionTestBanner({
    required this.check,
    required this.testing,
    required this.onTest,
    required this.idleSub,
    required this.connectedSub,
    this.checks = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final check = testing ? null : this.check;
    final color = testing
        ? app.colors.status.running
        : check == null
        ? app.colors.neutral.grey3
        : ConnectionStatusLabel.colorOf(check);
    final (title, sub) = _texts(check);
    final tinted = check != null;
    return Container(
      padding: EdgeInsets.all(app.dimensions.padding.m),
      decoration: BoxDecoration(
        color: tinted
            ? color.withValues(alpha: 0.08)
            : app.colors.primary.background2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: tinted
              ? color.withValues(alpha: 0.4)
              : app.colors.neutral.grey5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          _result(check, color, title, sub),
          if (checks.isNotEmpty)
            Semantics(
              label: app.intl.destinations.perms.checks,
              child: Padding(
                padding: const EdgeInsets.only(left: 30),
                child: Column(
                  spacing: 6,
                  children: [for (final c in checks) _checkLine(c)],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _checkLine(TestCheck c) {
    final colors = app.colors;
    final perms = app.intl.destinations.perms;
    final (Widget mark, Color text, String state) = switch (c.state) {
      TestCheckState.ok => (
        app.assets.icons.actions.check.build(
          size: 14,
          color: colors.status.success,
        ),
        colors.neutral.grey1,
        perms.allowed,
      ),
      TestCheckState.failed => (
        app.assets.icons.actions.close.build(
          size: 13,
          color: colors.status.error,
        ),
        colors.status.error,
        perms.denied,
      ),
      TestCheckState.running => (
        SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colors.status.running,
          ),
        ),
        colors.neutral.grey1,
        app.intl.connections.testing,
      ),
      TestCheckState.pending => (
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: colors.neutral.grey4,
            shape: BoxShape.circle,
          ),
        ),
        colors.neutral.grey3,
        perms.unknown,
      ),
    };
    return Semantics(
      label: '${c.label}: $state',
      child: Row(
        spacing: 8,
        children: [
          SizedBox(width: 16, height: 16, child: Center(child: mark)),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48),
            child: Text(
              c.label,
              style: app.styles.s.copyWith(
                fontWeight: FontWeight.w600,
                color: text,
              ),
            ),
          ),
          Expanded(
            child: Text(
              c.detail,
              style: app.styles.s.copyWith(color: colors.neutral.grey3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _result(
    ConnectionCheckModel? check,
    Color color,
    String title,
    String sub,
  ) {
    return Row(
      children: [
        testing
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            : (check?.status == CheckStatus.connected
                      ? app.assets.icons.actions.check
                      : check == null
                      ? app.assets.icons.actions.info
                      : app.assets.icons.actions.warning)
                  .build(size: 18, color: color),
        app.dimensions.padding.m.gap(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: app.styles.m.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              if (sub.isNotEmpty)
                Text(
                  sub,
                  style: app.styles.s.copyWith(color: app.colors.neutral.grey3),
                ),
            ],
          ),
        ),
        app.dimensions.padding.m.gap(),
        PrimaryButton.secondary(
          onPressed: testing ? null : onTest,
          title: this.check == null
              ? app.intl.connections.test
              : app.intl.connections.testAgain,
          color: app.colors.surface.control,
          h: 36,
          horizontalPadding: 14,
        ),
      ],
    );
  }

  (String, String) _texts(ConnectionCheckModel? check) {
    if (testing) return (app.intl.connections.testing, '');
    if (check == null) return (app.intl.connections.notTestedYet, idleSub);
    final message = check.message ?? '';
    return switch (check.status) {
      CheckStatus.connected => (
        app.intl.connections.connected,
        connectedSub(check),
      ),
      CheckStatus.incompatible => (
        app.intl.connections.incompatibleTitle,
        app.intl.connections.incompatibleSub(
          server: check.serverVersion ?? '?',
          tool: check.toolVersion ?? '?',
        ),
      ),
      CheckStatus.toolMissing => (
        app.intl.connections.toolMissingTitle,
        message,
      ),
      CheckStatus.failed => (app.intl.connections.failedTitle, message),
    };
  }
}
