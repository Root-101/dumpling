import 'package:console/app_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// Next to a run whose backup the retention deleted: on hover, when
class DeletedTag extends StatelessWidget {
  final RunModel run;

  const DeletedTag(this.run, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return Tooltip(
      message: run.deletedLabel ?? '',
      child: Container(
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surface.control,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          app.intl.runs.deleted,
          style: app.styles.xs.copyWith(color: colors.text.secondary),
        ),
      ),
    );
  }
}
