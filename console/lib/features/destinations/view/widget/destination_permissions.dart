import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// What the last test of a destination says its access key may do: write
/// (the backups), delete (retention) and read (downloads), one row each.
/// Nothing for a check that didn't connect or has no permissions
class DestinationPermissions extends StatelessWidget {
  final ConnectionCheckModel? check;

  const DestinationPermissions(this.check, {super.key});

  /// Whether [check] has something to show
  static bool has(ConnectionCheckModel? check) =>
      check != null &&
      check.status == CheckStatus.connected &&
      check.canDelete != null;

  /// The three checks of a test, for the box of the form: writing runs
  /// first, and a test that didn't connect checked nothing else
  static List<TestCheck> checks(
    ConnectionCheckModel? check, {
    required bool testing,
  }) {
    final t = app.intl.destinations.perms;
    final connected = !testing && check?.status == CheckStatus.connected;
    TestCheckState of(CheckPermission? permission) => switch (permission) {
      CheckPermission.allowed when connected => TestCheckState.ok,
      CheckPermission.denied when connected => TestCheckState.failed,
      _ => TestCheckState.pending,
    };
    final read = of(check?.canRead);
    return [
      (
        label: t.write,
        detail: t.writeHow,
        state: testing
            ? TestCheckState.running
            : check == null
            ? TestCheckState.pending
            : connected
            ? TestCheckState.ok
            : TestCheckState.failed,
      ),
      (
        label: t.read,
        // connected and still not known: no backup to read yet
        detail: connected && read == TestCheckState.pending
            ? t.readHowLater
            : t.readHow,
        state: read,
      ),
      (label: t.delete, detail: t.deleteHow, state: of(check?.canDelete)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final check = this.check;
    if (!has(check)) return const SizedBox.shrink();
    final t = app.intl.destinations.perms;
    final canDelete = check!.canDelete ?? CheckPermission.unknown;
    final canRead = check.canRead ?? CheckPermission.unknown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        _row(t.write, CheckPermission.allowed, t.writeFor),
        _row(
          t.delete,
          canDelete,
          canDelete == CheckPermission.denied ? t.deleteDenied : t.deleteFor,
        ),
        _row(t.read, canRead, switch (canRead) {
          CheckPermission.allowed => t.readFor,
          CheckPermission.denied => t.readDenied,
          CheckPermission.unknown => t.readLater,
        }),
      ],
    );
  }

  Widget _row(String name, CheckPermission permission, String note) {
    final t = app.intl.destinations.perms;
    final colors = app.colors;
    final (label, color) = switch (permission) {
      CheckPermission.allowed => (t.allowed, colors.status.success),
      CheckPermission.denied => (t.denied, colors.status.error),
      CheckPermission.unknown => (t.unknown, colors.status.pending),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        SizedBox(
          width: 70,
          child: Text(
            name,
            style: app.styles.m.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: app.styles.m.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
        Expanded(
          child: Text(
            note,
            style: app.styles.m.copyWith(color: colors.neutral.grey3),
          ),
        ),
      ],
    );
  }
}
