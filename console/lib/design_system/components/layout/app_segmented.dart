import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// One of [values], side by side; null [value]: none of them (e.g. the
/// default of the workspace); null [onChanged]: disabled, dimmed
class AppSegmented<T> extends StatelessWidget {
  final List<T> values;
  final String Function(T value) labelOf;
  final T? value;
  final ValueChanged<T>? onChanged;

  /// Beside form fields: as tall as this and with their corners
  final double? height;

  /// In a page header: as tall as its buttons (40), with a larger text
  final bool large;

  const AppSegmented({
    required this.values,
    required this.labelOf,
    required this.value,
    required this.onChanged,
    this.height,
    this.large = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    final height = large ? 40.0 : this.height;
    final field = height != null && !large;
    return Opacity(
      opacity: onChanged == null ? 0.5 : 1,
      child: Container(
        height: height,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.surface.control,
          borderRadius: !field
              ? app.dimensions.radius.m
              : app.dimensions.border.borderRadius.s,
        ),
        child: Row(
          crossAxisAlignment: height == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.stretch,
          children: [
            for (final f in values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Semantics(
                    selected: f == value,
                    inMutuallyExclusiveGroup: true,
                    child: TextButton(
                      onPressed: onChanged == null ? null : () => onChanged!(f),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        tapTargetSize: height == null
                            ? null
                            : MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                        backgroundColor: f == value
                            ? colors.brand.primarySelected
                            : Colors.transparent,
                        foregroundColor: f == value
                            ? colors.text.primary
                            : colors.text.muted,
                        textStyle: (large ? app.styles.m : app.styles.s)
                            .copyWith(
                              fontFamily: AppText.sans,
                              fontWeight: f == value
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(field ? 6 : 7),
                        ),
                      ),
                      child: Text(labelOf(f)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
