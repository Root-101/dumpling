import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ConfigDialogNavigator {
  /// [onSave] gets the edited copy: null closes the dialog, a message stays
  /// in it. [onDelete], when given, is the *Delete config* of the footer
  Future<void> open({
    required BackupConfig config,
    required SourceNode? source,
    required DestinationNode? destination,
    required Future<String?> Function(BackupConfig config) onSave,
    Future<int?> Function(int? keepLast, int? keepDays)? nextDeletes,
    VoidCallback? onDelete,
    BuildContext? context,
  }) => StepsDialogTemplate.show(
    context: context,
    dialog: ConfigDialog(
      config: config,
      source: source,
      destination: destination,
      onSave: onSave,
      nextDeletes: nextDeletes,
      onDelete: onDelete,
    ),
  );
}

/// A config in a dialog of four steps: its name and schedule, its output
/// (object key and compression), the advanced settings (its retention) and a
/// review of everything with what the next run writes. It edits a copy; the canvas applies it to its draft (saved
/// with the canvas) and Backups saves it right away
class ConfigDialog extends StatefulWidget {
  static final ConfigDialogNavigator navigator = ConfigDialogNavigator();

  final BackupConfig config;
  final SourceNode? source;
  final DestinationNode? destination;
  final Future<String?> Function(BackupConfig config) onSave;

  /// How many backups the next run would delete with a retention; null
  /// answers nothing
  final Future<int?> Function(int? keepLast, int? keepDays)? nextDeletes;
  final VoidCallback? onDelete;

  const ConfigDialog({
    required this.config,
    required this.source,
    required this.destination,
    required this.onSave,
    this.nextDeletes,
    this.onDelete,
    super.key,
  });

  @override
  State<ConfigDialog> createState() => _ConfigDialogState();
}

class _ConfigDialogState extends State<ConfigDialog> {
  static const int _lastStep = 3;

  late BackupConfig _c = widget.config;
  int _step = 0;
  bool _saving = false;
  String? _error;

  String? get _nameError => ConfigRules.name(_c.name);
  String? get _cronError => ConfigRules.cron(_c.schedule);
  String? get _keyError => ConfigRules.objectKey(_c.objectKey);

  // The retention as typed: what the switch brings back, and what is wrong
  late bool _retention = _c.hasRetention;
  late String _last = '${_c.keepLast ?? ''}';
  late String _days = '${_c.keepDays ?? ''}';

  /// What the next run would delete with the retention typed; null: unknown
  int? _deletes;
  Timer? _asking;

  String? get _lastError =>
      _retention ? ConfigRules.keep(_last, ConfigRules.maxKeepLast) : null;
  String? get _daysError =>
      _retention ? ConfigRules.keep(_days, ConfigRules.maxKeepDays) : null;
  bool get _retentionValid => _lastError == null && _daysError == null;

  bool get _stepValid => switch (_step) {
    0 => _nameError == null && _cronError == null,
    1 => _keyError == null,
    2 => _retentionValid,
    _ =>
      _nameError == null &&
          _cronError == null &&
          _keyError == null &&
          _retentionValid,
  };

  @override
  void initState() {
    super.initState();
    _askDeletes();
  }

  @override
  void dispose() {
    _asking?.cancel();
    super.dispose();
  }

  /// The retention as typed goes to the config; with the switch off, or
  /// both rules empty, it has none
  void _setRetention({bool? on, String? last, String? days}) {
    _retention = on ?? _retention;
    _last = last ?? _last;
    _days = days ?? _days;
    // a first time on starts from a usual one, not from nothing
    if (on == true && _last.trim().isEmpty && _days.trim().isEmpty) {
      _last = '7';
      _days = '30';
    }
    final valid = _retention && _retentionValid;
    _set(
      _c.copyWith(
        keepLast: () => valid ? int.tryParse(_last.trim()) : null,
        keepDays: () => valid ? int.tryParse(_days.trim()) : null,
      ),
    );
    _askDeletes();
  }

  /// Asks, once the typing stops, how many backups the next run deletes
  void _askDeletes() {
    _asking?.cancel();
    final ask = widget.nextDeletes;
    if (ask == null || !_c.hasRetention) {
      _deletes = null;
      return;
    }
    final (last, days) = (_c.keepLast, _c.keepDays);
    _asking = Timer(const Duration(milliseconds: 400), () async {
      final deletes = await ask(last, days);
      // the answer of a retention typed over since is dropped
      if (!mounted || last != _c.keepLast || days != _c.keepDays) return;
      setState(() => _deletes = deletes);
    });
  }

  void _set(BackupConfig c) => setState(() {
    _c = c;
    _error = null;
  });

  Future<void> _next() async {
    if (!_stepValid || _saving) return;
    if (_step < _lastStep) {
      setState(() => _step++);
      return;
    }
    setState(() => _saving = true);
    final error = await widget.onSave(_c);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  // ---------- what the steps show ----------

  String get _base {
    final dest = widget.destination;
    final folder = _c.folderId == null ? null : FolderPath.show(_c.folderId!);
    return '${dest?.bucket ?? ''}${folder ?? ''}';
  }

  String get _route {
    final t = app.intl.canvas.inspector;
    return '${widget.source?.name ?? t.noSource} → '
        '${widget.destination == null ? t.noDestination : _base}';
  }

  String get _frequency {
    final schedule = _c.schedule;
    return schedule == null
        ? app.intl.canvas.workspaceDefault
        : Frequency.of(schedule).label;
  }

  /// The one the service computed, while the schedule is the saved one
  DateTime? get _nextRun =>
      _c.schedule == widget.config.schedule && _c.enabled ? _c.nextRun : null;

  String get _compression => switch (_c.compression) {
    null => app.intl.canvas.workspaceDefault,
    'gzip' => 'gzip',
    _ => app.intl.canvas.inspector.compressionNone,
  };

  /// `s3://bucket/folder/2026/10/27.dump.gz`, or why it writes nothing
  (String text, bool missing) get _writes {
    final t = app.intl.canvas.inspector;
    final db = widget.source;
    final dest = widget.destination;
    if (db == null && dest == null) return (t.missingBoth, true);
    if (db == null) return (t.missingSource, true);
    if (dest == null) return (t.missingDestination, true);
    final key = _c.objectKey;
    if (key == null) return (app.intl.canvas.workspaceDefault, false);
    final resolved = CanvasCubit.resolveKey(
      key,
      db.settings['database'] ?? db.name,
    );
    return (
      's3://$_base/$resolved${ConfigRules.extension(db, _c.compression)}',
      false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = app.intl.canvas.inspector;
    return StepsDialogTemplate(
      title: _c.name.trim().isEmpty ? widget.config.name : _c.name,
      description: _route,
      // a new config has no id until the canvas is saved
      titleTrailing: widget.config.id.startsWith(CanvasCubit.newPrefix)
          ? null
          : AppCopyId(
              id: widget.config.id,
              tooltip: app.intl.backups.copyConfigId,
              tag: true,
            ),
      icon: app.assets.icons.nodes.clock,
      width: 640,
      fullHeight: true,
      steps: [t.schedule, t.output, t.advanced, t.review],
      current: _step,
      footerLeading: widget.onDelete == null
          ? null
          : AppButton(
              label: app.intl.canvas.deleteConfig,
              type: AppButtonType.danger,
              onPressed: () {
                Navigator.of(context).pop();
                widget.onDelete!();
              },
            ),
      actions: [
        PrimaryButton.secondary(
          onPressed: _back,
          title: _step == 0 ? app.intl.common.cancel : app.intl.common.back,
          h: 40,
          horizontalPadding: 16,
        ),
        PrimaryButton.primary(
          onPressed: _stepValid ? _next : null,
          isLoading: _saving,
          title: _saving
              ? app.intl.common.saving
              : _step < _lastStep
              ? app.intl.common.next
              : app.intl.common.saveChanges,
          color: app.colors.primary.primaryAction,
          h: 40,
          horizontalPadding: 20,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            AppFormAlert(title: _error!),
            app.dimensions.padding.l.gap(),
          ],
          ...switch (_step) {
            0 => _schedule(),
            1 => _output(),
            2 => _advanced(),
            _ => _review(),
          },
        ],
      ),
    );
  }

  List<Widget> _schedule() {
    final t = app.intl.canvas.inspector;
    final colors = app.colors;
    final schedule = _c.schedule;
    final next = _nextRun;
    return [
      StepTitle(t.schedule),
      const SizedBox(height: 14),
      _Label(t.configName),
      const SizedBox(height: 6),
      _Input(
        value: _c.name,
        maxLength: ConfigRules.maxNameLength,
        error: _nameError,
        onChanged: (v) => _set(_c.copyWith(name: v)),
      ),
      const SizedBox(height: 6),
      if (_nameError == null &&
          CanvasGeometry.longName(
            _c.name,
            // the tag the node shows next to the name
            CanvasGeometry.configNameRoom(
              _c.enabled ? _c.schedule : app.intl.canvas.disabled,
            ),
          ))
        AppFieldWarning(app.intl.common.longName)
      else
        _Help(t.nameHelp),
      const SizedBox(height: 16),
      _Label(t.frequency),
      const SizedBox(height: 6),
      AppSegmented<Frequency>(
        values: Frequency.values,
        labelOf: (f) => f.label,
        value: schedule == null ? null : Frequency.of(schedule),
        // it writes the cron: off with it
        onChanged: !_c.enabled
            ? null
            : (f) {
                if (f == Frequency.cron) return;
                _set(_c.copyWith(schedule: () => Frequency.apply(f, schedule)));
              },
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(spacing: 4, children: [_Label(t.cron), const _CronInfo()]),
                const SizedBox(height: 6),
                _Input(
                  value: schedule ?? '',
                  hint: app.intl.canvas.workspaceDefault,
                  mono: true,
                  // a disabled config only runs with Run now: no cron to edit
                  enabled: _c.enabled,
                  error: _c.enabled ? _cronError : null,
                  // empty: back to the default of the workspace
                  onChanged: (v) => _set(
                    _c.copyWith(
                      schedule: () => v.trim().isEmpty ? null : v.trim(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: _Field(label: t.timeZone, value: 'UTC'),
          ),
        ],
      ),
      const SizedBox(height: 6),
      _Help(t.cronHelp),
      const SizedBox(height: 12),
      AppSwitchTile(
        title: t.enabled,
        subtitle: _c.enabled ? t.enabledOn : t.enabledOff,
        value: _c.enabled,
        onChanged: () => _set(_c.copyWith(enabled: !_c.enabled)),
      ),
      const SizedBox(height: 12),
      _Box(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.nextRun.toUpperCase(),
                  style: AppText.overline.copyWith(
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (schedule != null)
                Text(
                  schedule,
                  style: AppText.mono.copyWith(
                    fontSize: 12,
                    color: colors.text.secondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (next == null)
            Text(
              // the service computes it on save
              _c.enabled ? t.nextRunOnSave : t.enabledOff,
              style: app.styles.s.copyWith(color: colors.text.secondary),
            )
          else
            AppDateTime(time: next, alignment: CrossAxisAlignment.start),
        ],
      ),
    ];
  }

  List<Widget> _output() {
    final t = app.intl.canvas.inspector;
    final dest = widget.destination;
    final folder = _c.folderId == null ? null : FolderPath.show(_c.folderId!);
    return [
      _Summary(
        title: _c.name,
        sub: !_c.enabled
            ? app.intl.canvas.disabled
            : [
                _frequency,
                ?_c.schedule,
                if (_nextRun case final next?)
                  app.intl.time.utc(
                    time: app.dateFormatter.time.format(next.toUtc()),
                  ),
              ].join(' · '),
        onEdit: () => setState(() => _step = 0),
      ),
      const StepDivider(),
      Row(
        spacing: 4,
        children: [_Label(t.objectKey), const _PlaceholdersInfo()],
      ),
      const SizedBox(height: 6),
      _Input(
        value: _c.objectKey ?? '',
        hint: app.intl.canvas.workspaceDefault,
        mono: true,
        maxLength: ConfigRules.maxObjectKeyLength,
        error: _keyError,
        chips: _placeholders(),
        onChanged: (v) {
          final key = v.trim();
          _set(_c.copyWith(objectKey: () => key.isEmpty ? null : key));
        },
      ),
      const SizedBox(height: 6),
      _Help(
        dest == null
            ? t.connectDestination
            : folder != null
            ? t.relativeToFolder(folder: folder)
            : t.relativeToRoot(bucket: dest.bucket),
      ),
      const SizedBox(height: 16),
      _Label(t.compression),
      const SizedBox(height: 6),
      AppSegmented<String>(
        values: ConfigRules.compressions,
        labelOf: (v) => v == 'gzip' ? 'gzip' : t.compressionNone,
        value: _c.compression,
        onChanged: (v) => _set(_c.copyWith(compression: v)),
      ),
      if (ConfigRules.doubleCompression(
        widget.source,
        _c.compression ??
            app.di
                .find<WorkspacesCubit>()
                .state
                .data
                .current
                ?.defaults
                ?.compression,
      )) ...[
        const SizedBox(height: 6),
        AppFieldWarning(t.doubleCompression),
      ],
    ];
  }

  List<Widget> _advanced() {
    final t = app.intl.canvas.inspector;
    final colors = app.colors;
    final warning = colors.status.warning;
    final dest = widget.destination;
    final deletes = _deletes ?? 0;
    return [
      StepTitle(t.advanced),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: warning.withValues(alpha: 0.08),
          borderRadius: app.dimensions.radius.m,
          border: Border.all(color: warning.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            app.assets.icons.actions.info.build(size: 16, color: warning),
            Expanded(
              child: Text(
                t.advancedHint,
                style: app.styles.s.copyWith(color: warning),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      // the switch and its fields in one box, all at the same width
      _Box(
        padding: const EdgeInsets.all(4),
        children: [
          AppSwitchTile(
            title: t.retention,
            subtitle: _retention ? t.retentionOn : t.retentionOff,
            value: _retention,
            onChanged: () => _setRetention(on: !_retention),
          ),
          if (_retention)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            _Label(t.keepLast),
                            _Input(
                              value: _last,
                              suffix: t.keepLastUnit,
                              digits: true,
                              error: _lastError,
                              onChanged: (v) => _setRetention(last: v),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            _Label(t.keepDays),
                            _Input(
                              value: _days,
                              suffix: t.keepDaysUnit,
                              digits: true,
                              error: _daysError,
                              onChanged: (v) => _setRetention(days: v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _Help(t.retentionRule),
                  const SizedBox(height: 4),
                  _Help(t.retentionApplies),
                  if (_c.hasRetention && dest != null) ...[
                    if (dest.canDelete == CheckPermission.denied) ...[
                      const SizedBox(height: 10),
                      AppFieldWarning(t.retentionDenied(name: dest.name)),
                    ] else if (dest.canDelete != CheckPermission.allowed) ...[
                      const SizedBox(height: 10),
                      AppFieldWarning(t.retentionUntested(name: dest.name)),
                    ],
                  ],
                  if (_c.hasRetention && deletes > 0) ...[
                    const SizedBox(height: 10),
                    AppFieldWarning(t.retentionCount(n: deletes)),
                  ],
                ],
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _review() {
    final t = app.intl.canvas.inspector;
    final colors = app.colors;
    final next = _nextRun;
    final (writes, missing) = _writes;
    return [
      _ReviewBlock(
        title: '1 · ${t.schedule}',
        onEdit: () => setState(() => _step = 0),
        rows: [
          (t.configName, Text(_c.name)),
          if (_c.enabled) ...[
            (t.frequency, Text(_frequency)),
            (
              t.cron,
              Text(
                _c.schedule ?? app.intl.canvas.workspaceDefault,
                style: AppText.mono.copyWith(fontSize: 13),
              ),
            ),
          ] else
            (app.intl.backups.columnSchedule, Text(app.intl.canvas.disabled)),
          (
            t.nextRun,
            next == null
                ? Text(_c.enabled ? t.nextRunOnSave : t.enabledOff)
                : AppDateTime(
                    time: next,
                    alignment: CrossAxisAlignment.start,
                    style: app.styles.m,
                  ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _ReviewBlock(
        title: '2 · ${t.output}',
        onEdit: () => setState(() => _step = 1),
        rows: [
          (t.source, Text(widget.source?.name ?? t.noSource)),
          (
            t.destination,
            Text(widget.destination == null ? t.noDestination : _base),
          ),
          (
            t.objectKey,
            Text(
              _c.objectKey ?? app.intl.canvas.workspaceDefault,
              style: AppText.mono.copyWith(fontSize: 13),
            ),
          ),
          (t.compression, Text(_compression)),
        ],
      ),
      const SizedBox(height: 14),
      _ReviewBlock(
        title: '3 · ${t.advanced}',
        onEdit: () => setState(() => _step = 2),
        rows: [(t.retention, Text(_c.retentionLabel))],
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.brand.accent.withValues(alpha: 0.06),
          borderRadius: app.dimensions.radius.m,
          border: Border.all(color: colors.brand.accent.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              t.writes.toUpperCase(),
              style: AppText.overline.copyWith(
                color: colors.brand.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              writes,
              style: missing
                  ? app.styles.s.copyWith(color: colors.brand.accent)
                  : AppText.mono.copyWith(
                      fontSize: 12,
                      color: colors.brand.accent,
                    ),
            ),
          ],
        ),
      ),
    ];
  }
}

/// What a step before left, with the way back to it
class _Summary extends StatelessWidget {
  final String title;
  final String sub;
  final VoidCallback onEdit;

  const _Summary({
    required this.title,
    required this.sub,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return _Box(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: app.styles.l.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    sub,
                    style: app.styles.s.copyWith(color: colors.text.muted),
                  ),
                ],
              ),
            ),
            _EditButton(onPressed: onEdit),
          ],
        ),
      ],
    );
  }
}

/// A step in the review: its fields, label over value, and *Edit*
class _ReviewBlock extends StatelessWidget {
  final String title;
  final List<(String, Widget)> rows;
  final VoidCallback onEdit;

  const _ReviewBlock({
    required this.title,
    required this.rows,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return _Box(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: AppText.overline.copyWith(
                  fontSize: 12,
                  color: colors.brand.primary,
                ),
              ),
            ),
            _EditButton(onPressed: onEdit),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          runSpacing: 12,
          children: [
            for (final (label, value) in rows)
              FractionallySizedBox(
                widthFactor: 0.5,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        label,
                        style: app.styles.xs.copyWith(
                          color: colors.text.subtle,
                        ),
                      ),
                      DefaultTextStyle.merge(
                        style: app.styles.m.copyWith(
                          color: colors.text.primary,
                        ),
                        child: value,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _EditButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _EditButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return PrimaryButton.secondary(
      onPressed: onPressed,
      title: app.intl.common.edit,
      color: app.colors.surface.control,
      h: 32,
      horizontalPadding: 12,
    );
  }
}

/// A text field that follows [value] when it changes from outside (the
/// frequency writes the cron), without moving the cursor while typing
class _Input extends StatefulWidget {
  final String value;
  final String? hint;
  final String? error;
  final bool mono;
  final int? maxLength;
  final bool enabled;

  /// What the number is of, at the end of the field (`backups`)
  final String? suffix;

  /// Only digits can be typed
  final bool digits;

  /// Under the field, what a tap writes where the cursor is, each with what
  /// its tooltip says
  final List<AppPlaceholder> chips;
  final ValueChanged<String> onChanged;

  const _Input({
    required this.value,
    required this.onChanged,
    this.hint,
    this.error,
    this.mono = false,
    this.maxLength,
    this.enabled = true,
    this.suffix,
    this.digits = false,
    this.chips = const [],
  });

  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(covariant _Input oldWidget) {
    super.didUpdateWidget(oldWidget);
    // what the draft keeps is trimmed: only a real change replaces the text
    if (widget.value.trim() != _controller.text.trim()) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: app.dimensions.radius.s,
          borderSide: BorderSide(color: color, width: width),
        );
    final field = _field(colors, border);
    if (widget.chips.isEmpty) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        field,
        AppPlaceholderChips(
          items: widget.chips,
          controller: _controller,
          maxLength: widget.maxLength,
          onAdded: () => widget.onChanged(_controller.text),
        ),
      ],
    );
  }

  Widget _field(
    AppColors colors,
    OutlineInputBorder Function(Color, [double]) border,
  ) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      maxLength: widget.maxLength,
      enabled: widget.enabled,
      keyboardType: widget.digits ? TextInputType.number : null,
      inputFormatters: [
        if (widget.digits) FilteringTextInputFormatter.digitsOnly,
      ],
      style: (widget.mono ? AppText.mono : const TextStyle()).copyWith(
        fontSize: widget.mono ? 12 : 13,
        color: widget.enabled ? colors.text.primary : colors.text.subtle,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixText: widget.suffix,
        suffixStyle: app.styles.s.copyWith(color: colors.text.subtle),
        errorText: widget.error,
        errorMaxLines: 5,
        counterText: '',
        isDense: true,
        filled: true,
        fillColor: colors.surface.surface1,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        enabledBorder: border(colors.surface.border),
        disabledBorder: border(colors.surface.border.withValues(alpha: 0.5)),
        focusedBorder: border(colors.brand.primary, 2),
        errorBorder: border(colors.status.error),
        focusedErrorBorder: border(colors.status.error, 2),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: app.styles.m.copyWith(
      fontWeight: FontWeight.w600,
      color: app.colors.text.secondary,
    ),
  );
}

/// The placeholders of an object key and what each writes
List<AppPlaceholder> _placeholders() {
  final h = app.intl.canvas.inspector.placeholderHelp;
  return [
    ('{yyyy}', h.year),
    ('{MM}', h.month),
    ('{dd}', h.day),
    ('{HH}', h.hour),
    ('{mm}', h.minute),
    ('{db}', h.db),
    ('{run_id}', h.runId),
  ];
}

/// Info icon by the object key: on hover or tap, what each placeholder writes
/// (those of the service's `ObjectKey.render`)
class _PlaceholdersInfo extends StatelessWidget {
  const _PlaceholdersInfo();

  @override
  Widget build(BuildContext context) {
    final t = app.intl.canvas.inspector;
    final colors = app.colors;
    return Tooltip(
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 30),
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.all(12),
      richMessage: placeholdersInfo(
        intro: t.placeholdersIntro,
        items: _placeholders(),
        footer: t.placeholdersOther,
      ),
      child: Semantics(
        button: true,
        label: t.placeholders,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: app.assets.icons.actions.info.build(
            size: 16,
            color: colors.text.subtle,
          ),
        ),
      ),
    );
  }
}

/// Info icon by the cron: on hover or tap, its five fields drawn over a
/// `* * * * *`, some examples and the syntax (that of the service's `Cron`)
class _CronInfo extends StatelessWidget {
  const _CronInfo();

  @override
  Widget build(BuildContext context) {
    final t = app.intl.canvas.inspector;
    final f = t.cronField;
    final e = t.cronExample;
    final colors = app.colors;
    final mono = AppText.mono.copyWith(fontSize: 12);
    final accent = mono.copyWith(color: colors.brand.accent);
    return Tooltip(
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 30),
      constraints: const BoxConstraints(maxWidth: 480),
      padding: const EdgeInsets.all(12),
      richMessage: TextSpan(
        children: [
          TextSpan(text: '${t.cronInfoIntro}\n'),
          // the fields over a `* * * * *`, in a dark box as the design draws it
          WidgetSpan(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.primary.background1,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '┌───────────── ${f.minute}\n'
                          '│ ┌─────────── ${f.hour}\n'
                          '│ │ ┌───────── ${f.day}\n'
                          '│ │ │ ┌─────── ${f.month}\n'
                          '│ │ │ │ ┌───── ${f.weekday}\n'
                          '│ │ │ │ │\n',
                      style: mono,
                    ),
                    TextSpan(text: '* * * * *', style: accent),
                  ],
                ),
              ),
            ),
          ),
          for (final (cron, text) in [
            ('0 * * * *', e.hourly),
            ('*/15 * * * *', e.quarter),
            ('0 2 * * *', e.daily),
            ('0 3 * * 0', e.sundays),
            ('30 1 1 * *', e.monthly),
          ]) ...[
            // padded so the descriptions line up, as in the design
            TextSpan(text: '\n${cron.padRight(14)}', style: accent),
            TextSpan(text: text),
          ],
          TextSpan(
            text: '\n\n${t.cronInfoSyntax}',
            style: TextStyle(color: colors.text.subtle),
          ),
        ],
      ),
      child: Semantics(
        button: true,
        label: t.cronInfo,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: app.assets.icons.actions.info.build(
            size: 16,
            color: colors.text.subtle,
          ),
        ),
      ),
    );
  }
}

class _Help extends StatelessWidget {
  final String text;

  const _Help(this.text);

  @override
  Widget build(BuildContext context) =>
      Text(text, style: app.styles.s.copyWith(color: app.colors.text.subtle));
}

/// Read only value with its label
class _Field extends StatelessWidget {
  final String label;
  final String value;

  const _Field({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        const SizedBox(height: 6),
        Container(
          height: 42,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: colors.surface.surface1,
            borderRadius: app.dimensions.radius.s,
            border: Border.all(color: colors.surface.border),
          ),
          child: Text(
            value,
            style: app.styles.m,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;

  const _Box({required this.children, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) {
    final colors = app.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.surface.surface1,
        borderRadius: app.dimensions.radius.m,
        border: Border.all(color: colors.surface.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}
