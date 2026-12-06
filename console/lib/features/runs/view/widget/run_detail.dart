import 'package:console/app_exporter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class RunDialogNavigator {
  /// [workspace]: out of the run log (Backups)
  Future<void> open(RunModel run, {String? workspace}) => app.dialog.open(
    dialog: RunDialog(run: run, workspace: workspace),
  );
}

/// A run in a dialog: its status, config, source and destination; how it
/// ended (or a generic progress while it runs); when, how long, why and how
/// big; its steps and its log. It loads the detail (the log) when it opens
class RunDialog extends StatefulWidget {
  static final RunDialogNavigator navigator = RunDialogNavigator();

  /// The run of the list; the detail replaces it once loaded
  final RunModel run;
  final String? workspace;

  const RunDialog({required this.run, this.workspace, super.key});

  @override
  State<RunDialog> createState() => _RunDialogState();
}

class _RunDialogState extends State<RunDialog> {
  @override
  void initState() {
    super.initState();
    context.read<RunsCubit>().detail(widget.run, workspace: widget.workspace);
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.select<RunsCubit, RunModel?>(
      (c) => c.state.data.details[widget.run.id],
    );
    final run = detail ?? widget.run;
    final colors = app.colors;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: AppDialogFrame(
        color: colors.primary.backgroundForm,
        child: SizedBox(
          width: 760,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(run: run),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Result(run: run, workspace: widget.workspace),
                      20.gap(),
                      _Meta(run: run),
                      22.gap(),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final steps = _Steps(run: run);
                          final log = _Log(run: run, loaded: detail != null);
                          // side by side when there is room
                          if (constraints.maxWidth < 640) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [steps, 22.gap(), log],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(width: 240, child: steps),
                              24.gap(),
                              Expanded(child: log),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              _Footer(run: run, workspace: widget.workspace),
            ],
          ),
        ),
      ),
    );
  }
}

/// *Edit config* (the canvas), *Close*, and the run again once it ended:
/// *Retry now* after a failure, *Run again* after a success
class _Footer extends StatelessWidget {
  final RunModel run;
  final String? workspace;

  const _Footer({required this.run, this.workspace});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    final t = app.intl.runs;
    final slug = workspace ?? context.read<RunsCubit>().state.data.workspace;
    final ended =
        run.status == RunStatus.success || run.status == RunStatus.failed;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.neutral.grey5.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        spacing: 10,
        children: [
          if (run.configId != null && slug != null)
            InkWell(
              onTap: () {
                Navigator.of(context).pop();
                CanvasScreen.navigator.go(workspace: slug);
              },
              child: Text(
                app.intl.backups.editConfig,
                style: app.styles.m.copyWith(
                  color: colors.primary.primaryFaded,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.primary.primaryFaded,
                ),
              ),
            ),
          const Spacer(),
          AppButton(
            label: app.intl.common.close,
            type: AppButtonType.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
          if (ended && run.configId != null)
            AppButton(
              label: run.status == RunStatus.failed ? t.retryNow : t.runAgain,
              onPressed: () async {
                final cubit = context.read<RunsCubit>();
                final root = app.context;
                Navigator.of(context).pop();
                final started = await cubit.runAgain(run, workspace: workspace);
                if (started && root.mounted) {
                  app.snack.showSuccess(
                    message: t.runStarted(name: run.configName),
                    context: root,
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final RunModel run;

  const _Header({required this.run});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 24, 18),
      decoration: BoxDecoration(
        color: colors.surface.surface1,
        border: Border(
          bottom: BorderSide(
            color: colors.neutral.grey5.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: RunStatusLabel.colorOf(run.status)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: RunStatusLabel(run.status),
                    ),
                    10.gap(),
                    Flexible(
                      child: AppCopyId(
                        id: run.id,
                        tooltip: app.intl.runs.copyRunId,
                      ),
                    ),
                  ],
                ),
                4.gap(),
                Text(
                  run.configName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: app.styles.h3.copyWith(
                    height: 28 / 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${run.sourceName} → ${run.destinationName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.mono.copyWith(
                    fontSize: 13,
                    color: colors.neutral.grey3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How it ended: where the file went, the error, or a generic progress
class _Result extends StatelessWidget {
  final RunModel run;
  final String? workspace;

  const _Result({required this.run, this.workspace});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.runs;
    final colors = app.colors;
    final color = RunStatusLabel.colorOf(run.status);
    final size = run.sizeBytes;
    final running = run.status == RunStatus.running;
    // why its file can't be downloaded, and whether it is no longer there
    final why = run.notDownloadable;
    final gone =
        run.backup == BackupState.deleted ||
        run.backup == BackupState.replaced ||
        run.backup == BackupState.missing;
    final (String title, Widget body) = switch (run.status) {
      RunStatus.success => (
        t.resultSuccess,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            // selectable: to copy where the file went
            SelectionArea(
              child: Text(
                run.location ?? '—',
                style: AppText.mono.copyWith(
                  fontSize: 12,
                  // gone: struck through
                  color: gone ? colors.text.subtle : colors.text.primary,
                  decoration: gone ? TextDecoration.lineThrough : null,
                  decorationColor: colors.text.subtle,
                ),
              ),
            ),
            if (why != null)
              Text(
                why,
                style: app.styles.s.copyWith(color: colors.text.secondary),
              ),
          ],
        ),
      ),
      RunStatus.failed => (
        t.resultFailed,
        // selectable: to copy the error
        SelectionArea(
          child: Text(
            run.error ?? '—',
            style: AppText.mono.copyWith(
              fontSize: 12,
              color: colors.text.primary,
            ),
          ),
        ),
      ),
      RunStatus.queued => (
        RunStatusLabel.labelOf(run.status),
        Text(
          t.resultQueued,
          style: app.styles.s.copyWith(color: colors.neutral.grey3),
        ),
      ),
      RunStatus.running => (
        size == null || size <= 0
            ? t.inProgress
            : switch (run.percent) {
                final percent? => t.soFarOf(
                  percent: percent,
                  size: app.storageFormatter.formatSize(size),
                ),
                null => t.soFar(size: app.storageFormatter.formatSize(size)),
              },
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            4.gap(),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              // how far it is against the last backup; moving, without one
              child: LinearProgressIndicator(
                value: run.progress,
                minHeight: 6,
                color: color,
                backgroundColor: color.withValues(alpha: 0.16),
              ),
            ),
          ],
        ),
      ),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: app.dimensions.border.borderRadius.s,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // a run in progress has its bar instead, as wide as the box
          if (!running) ...[
            SizedBox.square(
              dimension: 18,
              child: Center(
                child: RunStatusLabel.glyphOf(run.status, size: 14),
              ),
            ),
            10.gap(),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: app.styles.m.copyWith(
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                    if (running) ...[
                      12.gap(),
                      Text(
                        t.resultRunning,
                        style: app.styles.s.copyWith(
                          color: colors.neutral.grey3,
                        ),
                      ),
                    ],
                  ],
                ),
                2.gap(),
                body,
              ],
            ),
          ),
          // once the detail says what can be done with the file
          if (run.backup != null) ...[
            12.gap(),
            Tooltip(
              message: why ?? '',
              // the secondary button looks the same disabled: dim it
              child: Opacity(
                opacity: why == null ? 1 : 0.45,
                child: PrimaryButton.secondary(
                  title: t.download,
                  icon: app.assets.icons.actions.download,
                  color: colors.surface.control,
                  h: 36,
                  horizontalPadding: 14,
                  onPressed: why != null
                      ? null
                      : () async {
                          final root = app.context;
                          final error = await context
                              .read<RunsCubit>()
                              .download(run, workspace: workspace);
                          if (error != null && root.mounted) {
                            app.snack.showError(message: error, context: root);
                          }
                        },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// When it started, how long it took, why it ran and how big it came out
class _Meta extends StatelessWidget {
  final RunModel run;

  const _Meta({required this.run});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.runs;
    final colors = app.colors;
    final value = app.styles.l.copyWith(
      color: colors.text.primary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final size = run.written;
    Widget item(String label, Widget child) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: app.styles.s.copyWith(color: colors.neutral.grey4),
          ),
          2.gap(),
          child,
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        item(
          t.columnStarted,
          AppDateTime(
            time: run.startedAt,
            alignment: CrossAxisAlignment.start,
            style: value,
          ),
        ),
        item(
          t.columnDuration,
          Text(
            RunsScreen.durationOf(
              // so far, on the clock of the service: each event repaints it
              run.status == RunStatus.running
                  ? app.clock.now().difference(run.startedAt)
                  : run.duration,
            ),
            style: value,
          ),
        ),
        item(
          t.columnStartedBy,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(run.byApi ? t.api : run.startedBy, style: value),
              if (run.byApi)
                Text(
                  [?run.keyName, ?run.label].join(' · '),
                  style: app.styles.s.copyWith(color: colors.neutral.grey4),
                ),
            ],
          ),
        ),
        item(
          t.columnSize,
          Text(
            size == null ? '—' : app.storageFormatter.formatSize(size),
            style: value,
          ),
        ),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  final RunModel run;

  const _Steps({required this.run});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.runs;
    final colors = app.colors;
    final labels = [
      t.stepConnect(name: run.sourceName),
      t.stepDump(name: run.destinationName),
    ];
    final steps = run.steps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // as tall as the title row of the log, so both titles line up
        SizedBox(
          height: 30,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _SectionTitle(t.steps),
          ),
        ),
        10.gap(),
        for (final (i, step) in steps.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    _StepDot(state: step.state),
                    // the line to the next step
                    Expanded(
                      child: Container(
                        width: 1,
                        constraints: const BoxConstraints(minHeight: 18),
                        color: i == steps.length - 1
                            ? colors.neutral.transparent
                            : colors.neutral.grey5,
                      ),
                    ),
                  ],
                ),
                12.gap(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          labels[i],
                          style: app.styles.l.copyWith(
                            color: _pending(step.state)
                                ? colors.neutral.grey4
                                : colors.text.primary,
                          ),
                        ),
                        if (_subOf(step) case final sub?)
                          Text(
                            sub,
                            style: app.styles.s.copyWith(
                              color: colors.neutral.grey4,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static bool _pending(RunStepState state) =>
      state == RunStepState.waiting || state == RunStepState.skipped;

  static String? _subOf(RunStep step) => switch (step.state) {
    RunStepState.skipped => app.intl.runs.stepSkipped,
    RunStepState.waiting => app.intl.runs.stepWaiting,
    RunStepState.running => app.intl.runs.inProgress,
    _ => step.duration == null ? null : RunsScreen.durationOf(step.duration),
  };
}

class _StepDot extends StatelessWidget {
  final RunStepState state;

  const _StepDot({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    // a step looks like a run with its state
    final status = switch (state) {
      RunStepState.done => RunStatus.success,
      RunStepState.failed => RunStatus.failed,
      RunStepState.running => RunStatus.running,
      _ => null,
    };
    final color = status == null ? null : RunStatusLabel.colorOf(status);
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color?.withValues(alpha: 0.14),
        border: Border.all(color: color ?? colors.neutral.grey5),
      ),
      child: status == null ? null : RunStatusLabel.glyphOf(status, size: 12),
    );
  }
}

/// The log as the service wrote it, with its UTC times, and a button to copy
/// it
class _Log extends StatelessWidget {
  final RunModel run;
  final bool loaded;

  const _Log({required this.run, required this.loaded});

  @override
  Widget build(BuildContext context) {
    final t = app.intl.runs;
    final colors = app.colors;
    final mono = AppText.mono.copyWith(
      fontSize: 12,
      color: colors.neutral.grey2,
    );
    final log = run.log ?? const <RunLogLine>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 30,
          child: Row(
            children: [
              _SectionTitle(t.log),
              const Spacer(),
              if (log.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: run.logText));
                    app.snack.showSuccess(
                      message: t.logCopied,
                      context: app.context,
                    );
                  },
                  icon: app.assets.icons.actions.duplicate.build(
                    size: 14,
                    color: colors.neutral.grey3,
                  ),
                  label: Text(
                    t.copyLog,
                    style: app.styles.s.copyWith(color: colors.neutral.grey2),
                  ),
                ),
            ],
          ),
        ),
        8.gap(),
        Container(
          constraints: const BoxConstraints(minHeight: 120),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.primary.background1,
            borderRadius: app.dimensions.border.borderRadius.s,
            border: Border.all(
              color: colors.neutral.grey5.withValues(alpha: 0.6),
            ),
          ),
          child: !loaded
              ? const Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : log.isEmpty
              // not a line yet: queued, or just started
              ? Text(
                  run.status == RunStatus.running ||
                          run.status == RunStatus.queued
                      ? t.logLive
                      : t.noLog,
                  style: app.styles.s.copyWith(color: colors.neutral.grey3),
                )
              // selectable, to copy a few lines (the button copies it all)
              : SelectionArea(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        for (final (i, line) in log.indexed)
                          TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    '${app.dateFormatter.clock.format(line.at.toUtc())}  ',
                                style: mono.copyWith(
                                  color: colors.surface.wire,
                                ),
                              ),
                              TextSpan(
                                text: line.message,
                                style: line.message.startsWith('Failed:')
                                    ? mono.copyWith(color: colors.status.error)
                                    : null,
                              ),
                              if (i < log.length - 1)
                                const TextSpan(text: '\n'),
                            ],
                          ),
                      ],
                    ),
                    style: mono.copyWith(height: 20 / 12),
                  ),
                ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: app.styles.s.copyWith(
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
        color: app.colors.primary.primaryFaded,
      ),
    );
  }
}
