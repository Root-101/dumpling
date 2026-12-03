import 'package:console/app_exporter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SourceFormNavigator {
  /// Opens the dialog with its own [SourceFormCubit]. With [source] it edits
  /// it; with [duplicate] too it creates a copy (the password isn't copied:
  /// the API never returns it)
  Future<void> open(
    BuildContext context, {
    required String workspace,
    required List<SourceTypeModel> types,
    SourceModel? source,
    bool duplicate = false,
  }) async {
    final editing = source != null && !duplicate;
    final formCubit = SourceFormCubit(
      auth: app.di.find(),
      repo: app.di.find(),
      workspace: workspace,
      sourceId: editing ? source.id : null,
    );

    await StepsDialogTemplate.show(
      context: context,
      dialog: BlocProvider.value(
        value: formCubit,
        child: SourceForm(types: types, source: source, duplicate: duplicate),
      ),
    );
    await formCubit.close();
  }
}

/// Dialog of a source in three steps: its type, how it connects (fields or a
/// connection URL, TLS) with the test of that connection (always run by the
/// service), and a summary with the dump format. Once saved it reloads the list
class SourceForm extends StatefulWidget {
  static final SourceFormNavigator navigator = SourceFormNavigator();

  /// Id of the dialog's [LoadingOverlay]
  static const String loadingId = 'source-form';

  final List<SourceTypeModel> types;
  final SourceModel? source;
  final bool duplicate;

  const SourceForm({
    required this.types,
    this.source,
    this.duplicate = false,
    super.key,
  });

  @override
  State<SourceForm> createState() => _SourceFormState();
}

class _SourceFormState extends State<SourceForm> {
  static const int _nameMaxLength = 64;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController();
  final _databaseController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  /// 0: type, 1: connection and the test, 2: summary and dump format
  int _step = 0;

  late String _type;
  bool _byUrl = false;
  String _dumpFormat = PostgresSettingsModel.custom;
  String _sslMode = PostgresSettingsModel.sslRequire;

  /// What the last test of the form found; any change clears it
  ConnectionCheckModel? _check;

  /// After the first submit attempt it validates on every change
  bool _submitted = false;

  /// API errors per field; cleared when that field is edited
  Map<String, String> _serverErrors = const {};

  /// API error that doesn't belong to a field
  String? _formError;

  late final SourceFormCubit cubit = context.read<SourceFormCubit>();

  bool get _editing => widget.source != null && !widget.duplicate;

  @override
  void initState() {
    super.initState();
    final source = widget.source;
    _type =
        source?.type ??
        widget.types.where((t) => t.enabled).firstOrNull?.type ??
        SourceTypes.postgres;
    final pg = source?.postgres;
    if (source != null) {
      _nameController.text = widget.duplicate
          ? app.intl.sources.copyName(name: source.name)
          : source.name;
    }
    if (pg != null) {
      _hostController.text = pg.host;
      _portController.text = '${pg.port}';
      _databaseController.text = pg.database;
      _usernameController.text = pg.username;
      _dumpFormat = pg.dumpFormat;
      _sslMode = pg.sslMode;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _urlController,
      _hostController,
      _portController,
      _databaseController,
      _usernameController,
      _passwordController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  SourceFormModel _draft() => SourceFormModel(
    name: _nameController.text.trim(),
    type: _type,
    connectionUrl: _byUrl ? _urlController.text.trim() : null,
    host: _hostController.text.trim(),
    port: int.tryParse(_portController.text.trim()),
    database: _databaseController.text.trim(),
    username: _usernameController.text.trim(),
    password: _byUrl ? null : _passwordController.text,
    dumpFormat: _dumpFormat,
    sslMode: _sslMode,
  );

  bool _validate() {
    if (!_submitted) setState(() => _submitted = true);
    return _formKey.currentState?.validate() ?? false;
  }

  bool get _busy =>
      cubit.state is SourceFormProcessInProgressState ||
      cubit.state is SourceFormTestingState;

  static const int _lastStep = 2;

  /// The last test reached the server (a newer server or a missing `pg_dump`
  /// still shows, but doesn't stop it from being saved)
  bool get _connected => _check != null && _check!.status != CheckStatus.failed;

  bool get _dumpling => _type == SourceTypes.dumpling;

  /// The connection step waits for a test that connects
  bool get _blocked => _step == 1 && !_connected;

  /// *Next* checks the fields of the step on screen; on the last one it saves
  void _next() {
    if (_busy || !_validate() || _blocked) return;
    if (_step == _lastStep) {
      cubit.save(_draft(), tested: _check != null);
      return;
    }
    setState(() {
      _step++;
      // the next step validates once its own Next is pressed
      _submitted = false;
    });
    // nothing to fill in: its test runs by itself, and always connects
    if (_step == 1 && _dumpling && _check == null) cubit.test(_draft());
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step--);
  }

  void _test() {
    if (_busy || !_validate()) return;
    cubit.test(_draft());
  }

  /// A change makes the last test stale and clears the API error of [field]
  void _changed(String field) {
    setState(() {
      // the name isn't part of the connection
      if (field != SourceFormField.name) _check = null;
      if (_serverErrors.containsKey(field)) {
        _serverErrors = {..._serverErrors}..remove(field);
      }
    });
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? app.intl.common.required : null;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SourceFormCubit, SourceFormState>(
      listener: (context, state) {
        if (state is SourceFormProcessInProgressState) {
          app.loading.show(id: SourceForm.loadingId);
        } else {
          app.loading.hide(id: SourceForm.loadingId);
        }
        if (state is SourceFormTestedOkState) {
          setState(() {
            _check = state.check;
            _formError = null;
          });
        }
        if (state is SourceFormProcessingErrorState ||
            state is SourceFormTestingErrorState) {
          setState(() {
            _serverErrors = const {};
            _formError = switch (state) {
              SourceFormProcessingErrorState(:final exception) ||
              SourceFormTestingErrorState(
                :final exception,
              ) => exception.intlMessage,
              _ => null,
            };
          });
        }
        if (state is SourceFormValidationErrorState) {
          setState(() {
            _serverErrors = state.failValidations;
            _formError = null;
            // back to the step of the field the service refused
            final fields = state.failValidations.keys;
            if (fields.contains(SourceFormField.type) ||
                fields.contains(SourceFormField.name)) {
              _step = 0;
            } else if (fields.any((f) => f != SourceFormField.dumpFormat)) {
              _step = 1;
            }
          });
        }
        if (state is SourceFormProcessingOKState) {
          Navigator.of(context).pop();
          app.snack.showSuccess(
            message: _editing
                ? app.intl.sources.saved(name: state.source.name)
                : app.intl.sources.created(name: state.source.name),
            context: app.context,
          );
        }
      },
      child: StepsDialogTemplate(
        title: _editing
            ? app.intl.sources.editTitle
            : app.intl.sources.newTitle,
        description: app.intl.sources.formDescription,
        icon: app.assets.icons.nodes.database,
        loadingId: SourceForm.loadingId,
        fullHeight: true,
        steps: [
          app.intl.sources.stepType,
          app.intl.sources.stepConnection,
          app.intl.sources.stepOptions,
        ],
        current: _step,
        blockedNote: _blocked ? app.intl.connections.testToContinue : null,
        actions: [
          PrimaryButton.secondary(
            onPressed: _back,
            title: _step == 0 ? app.intl.common.cancel : app.intl.common.back,
            h: 40,
            horizontalPadding: 16,
          ),
          _NextButton(
            title: _step < _lastStep
                ? app.intl.common.next
                : _editing
                ? app.intl.common.saveChanges
                : app.intl.sources.createButton,
            onPressed: _blocked ? null : _next,
          ),
        ],
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_formError != null) ...[
                AppFormAlert(title: _formError!),
                app.dimensions.padding.l.gap(),
              ],
              ...switch (_step) {
                0 => [
                  AppFormInput(
                    controller: _nameController,
                    label: app.intl.sources.name,
                    hint: app.intl.sources.nameHint,
                    helperText: app.intl.sources.nameHelp,
                    autofocus: !_editing,
                    maxLength: _nameMaxLength,
                    warningText:
                        CanvasGeometry.longName(
                          _nameController.text,
                          CanvasGeometry.sourceNameRoom,
                        )
                        ? app.intl.common.longName
                        : null,
                    errorText: _serverErrors[SourceFormField.name],
                    validator: _required,
                    onChange: (_) => _changed(SourceFormField.name),
                    onSubmitted: (_) => _next(),
                  ),
                  app.dimensions.padding.l.gap(),
                  StepTitle(app.intl.sources.typeTitle),
                  app.dimensions.padding.m.gap(),
                  _buildTypes(),
                ],
                1 => [
                  _buildSummary(full: false),
                  const StepDivider(),
                  StepTitle(
                    _dumpling
                        ? app.intl.sources.dumplingConnectionTitle
                        : app.intl.sources.connectionTitle,
                  ),
                  app.dimensions.padding.l.gap(),
                  if (_dumpling)
                    _note(app.intl.sources.dumplingConnectionHelp)
                  else if (_type == SourceTypes.postgres) ...[
                    ..._buildPostgres(),
                    app.dimensions.padding.l.gap(),
                    ..._buildSslMode(),
                  ],
                  if (_dumpling || _type == SourceTypes.postgres) ...[
                    app.dimensions.padding.xl.gap(),
                    BlocBuilder<SourceFormCubit, SourceFormState>(
                      builder: (context, state) => ConnectionTestBanner(
                        check: _check,
                        testing: state is SourceFormTestingState,
                        onTest: _test,
                        idleSub: _dumpling
                            ? app.intl.sources.dumplingTestIdle
                            : app.intl.sources.testIdle,
                        connectedSub: (check) => SourceTypeLook.connectedSub(
                          _type,
                          check,
                          user: _byUrl
                              ? _urlParts()?.username ?? ''
                              : _usernameController.text.trim(),
                        ),
                      ),
                    ),
                  ],
                ],
                _ => [
                  _buildSummary(),
                  const StepDivider(),
                  StepTitle(app.intl.sources.optionsTitle),
                  app.dimensions.padding.l.gap(),
                  if (_dumpling)
                    _note(app.intl.sources.dumplingOptionsHelp)
                  else if (_type == SourceTypes.postgres)
                    ..._buildDumpFormat(),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  /// What the last step saves: name, host and the tested connection; not
  /// [full], the type and name picked in the first step
  Widget _buildSummary({bool full = true}) {
    final parts = _byUrl ? _urlParts() : null;
    final host = _dumpling
        ? app.intl.sources.thisDumpling
        : _byUrl
        ? (parts == null ? '—' : '${parts.host}:${parts.port}')
        : '${_hostController.text.trim()}:'
              '${_portController.text.trim().isEmpty ? PostgresSettingsModel.defaultPort : _portController.text.trim()}';
    final name = _nameController.text.trim();
    if (!full) {
      return StepSummary([
        SummaryCell(
          label: app.intl.sources.columnType,
          value: SourceTypeLook.labelOf(_type),
        ),
        SummaryCell(
          label: app.intl.sources.name,
          value: _nameController.text.trim().isEmpty
              ? '—'
              : _nameController.text.trim(),
        ),
      ]);
    }
    return StepSummary([
      SummaryCell(
        label: app.intl.sources.name,
        value: name.isEmpty ? '—' : name,
      ),
      SummaryCell(label: app.intl.sources.host, value: host),
      // the last step is reached only after a test that connected
      SummaryCell(
        label: app.intl.connections.connection,
        value: _dumpling
            ? app.intl.sources.tested
            : _sslMode == PostgresSettingsModel.sslDisable
            ? app.intl.sources.testedTlsOff
            : app.intl.sources.testedTlsOn,
        color: app.colors.status.success,
      ),
    ]);
  }

  Widget _buildTypes() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = app.dimensions.padding.sm;
        final width = (constraints.maxWidth - 2 * gap) / 3;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final type in widget.types)
              SizedBox(
                width: width,
                child: TypeTile(
                  look: SourceTypeLook.lookOf(type.type),
                  label: SourceTypeLook.labelOf(type.type),
                  sub: SourceTypeLook.toolOf(type.type),
                  selected: type.type == _type,
                  // a saved source of a type no longer available keeps it
                  enabled: type.enabled || type.type == widget.source?.type,
                  onTap: () {
                    if (type.type == _type) return;
                    setState(() => _type = type.type);
                    _changed(SourceFormField.type);
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _buildPostgres() {
    final gap = app.dimensions.padding.sm;
    return [
      _label(app.intl.sources.connectWith),
      app.dimensions.padding.s.gap(),
      _Segmented(
        options: [app.intl.sources.byFields, app.intl.sources.byUrl],
        selected: _byUrl ? 1 : 0,
        onChanged: (index) {
          setState(() => _byUrl = index == 1);
          _changed(SourceFormField.connectionUrl);
        },
      ),
      app.dimensions.padding.l.gap(),
      if (_byUrl)
        ..._buildUrl()
      else ...[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: AppFormInput(
                controller: _hostController,
                label: app.intl.sources.host,
                hint: 'pg-prod-01.internal',
                errorText: _serverErrors[SourceFormField.host],
                validator: _required,
                onChange: (_) => _changed(SourceFormField.host),
                onSubmitted: (_) => _next(),
              ),
            ),
            gap.gap(),
            Expanded(
              child: AppFormInput(
                controller: _portController,
                label: app.intl.sources.port,
                hint: '${PostgresSettingsModel.defaultPort}',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                errorText: _serverErrors[SourceFormField.port],
                validator: (v) {
                  final port = int.tryParse(v?.trim() ?? '');
                  return v == null ||
                          v.trim().isEmpty ||
                          (port != null && port >= 1 && port <= 65535)
                      ? null
                      : app.intl.sources.portInvalid;
                },
                onChange: (_) => _changed(SourceFormField.port),
                onSubmitted: (_) => _next(),
              ),
            ),
          ],
        ),
        app.dimensions.padding.l.gap(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppFormInput(
                controller: _databaseController,
                label: app.intl.sources.database,
                hint: 'orders',
                errorText: _serverErrors[SourceFormField.database],
                validator: _required,
                onChange: (_) => _changed(SourceFormField.database),
                onSubmitted: (_) => _next(),
              ),
            ),
            gap.gap(),
            Expanded(
              child: AppFormInput(
                controller: _usernameController,
                label: app.intl.sources.username,
                hint: 'dumpling_backup',
                errorText: _serverErrors[SourceFormField.username],
                validator: _required,
                onChange: (_) => _changed(SourceFormField.username),
                onSubmitted: (_) => _next(),
              ),
            ),
          ],
        ),
        app.dimensions.padding.l.gap(),
        AppFormPasswordInput(
          controller: _passwordController,
          label: app.intl.sources.password,
          hint: _editing ? app.intl.sources.passwordKeepHint : null,
          helperText: app.intl.sources.passwordHelp,
          errorText: _serverErrors[SourceFormField.password],
          // editing, an empty one keeps the saved password
          validator: _editing ? null : _required,
          onChange: (_) => _changed(SourceFormField.password),
          onSubmitted: (_) => _next(),
        ),
      ],
    ];
  }

  List<Widget> _buildDumpFormat() {
    return [
      _label(app.intl.sources.dumpFormat),
      app.dimensions.padding.s.gap(),
      _Segmented(
        options: [app.intl.sources.formatCustom, app.intl.sources.formatPlain],
        selected: _dumpFormat == PostgresSettingsModel.plain ? 1 : 0,
        onChanged: (index) {
          setState(
            () => _dumpFormat = index == 1
                ? PostgresSettingsModel.plain
                : PostgresSettingsModel.custom,
          );
          _changed(SourceFormField.dumpFormat);
        },
      ),
      if (_serverErrors[SourceFormField.dumpFormat] case final error?)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            error,
            style: app.styles.s.copyWith(color: app.colors.primary.error),
          ),
        ),
    ];
  }

  List<Widget> _buildSslMode() {
    final t = app.intl.sources;
    final disabled = _sslMode == PostgresSettingsModel.sslDisable;
    return [
      _label(t.sslMode),
      app.dimensions.padding.s.gap(),
      _Segmented(
        options: [t.sslRequire, t.sslDisable],
        selected: disabled ? 1 : 0,
        onChanged: (index) {
          setState(
            () => _sslMode = index == 1
                ? PostgresSettingsModel.sslDisable
                : PostgresSettingsModel.sslRequire,
          );
          _changed(SourceFormField.sslMode);
        },
      ),
      app.dimensions.padding.s.gap(),
      if (_serverErrors[SourceFormField.sslMode] case final error?)
        Text(
          error,
          style: app.styles.s.copyWith(color: app.colors.primary.error),
        )
      else if (disabled)
        AppFieldWarning(t.sslDisableWarning)
      else
        Text(
          t.sslRequireHelp,
          style: app.styles.s.copyWith(color: app.colors.text.secondary),
        ),
    ];
  }

  List<Widget> _buildUrl() {
    final parts = _urlParts();
    final empty = _urlController.text.trim().isEmpty;
    return [
      AppFormInput(
        controller: _urlController,
        label: app.intl.sources.connectionUrl,
        hint: 'postgresql://user:password@host:5432/database',
        obscureText: false,
        errorText: _serverErrors[SourceFormField.connectionUrl],
        helperText: parts != null || empty
            ? (_editing
                  ? app.intl.sources.urlHelpEditing
                  : app.intl.sources.urlHelp)
            : null,
        validator: (v) =>
            _required(v) ??
            (_urlParts() == null ? app.intl.sources.urlInvalid : null),
        onChange: (_) => _changed(SourceFormField.connectionUrl),
        onSubmitted: (_) => _next(),
      ),
      if (parts != null) ...[
        app.dimensions.padding.m.gap(),
        Row(
          children: [
            for (final (index, (label, value)) in [
              (app.intl.sources.host, parts.host),
              (app.intl.sources.port, '${parts.port}'),
              (app.intl.sources.database, parts.database ?? '—'),
              (app.intl.sources.username, parts.username ?? '—'),
            ].indexed) ...[
              if (index > 0) app.dimensions.padding.s.gap(),
              Expanded(
                child: SummaryCell(label: label, value: value),
              ),
            ],
          ],
        ),
      ],
    ];
  }

  /// The URL read like the service does, without the password; null when it
  /// isn't a PostgreSQL one
  ({String host, int port, String? database, String? username})? _urlParts() {
    final uri = Uri.tryParse(_urlController.text.trim());
    if (uri == null ||
        !const ['postgresql', 'postgres'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return null;
    }
    String? part(String value) {
      if (value.isEmpty) return null;
      try {
        return Uri.decodeComponent(value);
      } catch (_) {
        return value;
      }
    }

    final colon = uri.userInfo.indexOf(':');
    return (
      host: uri.host,
      port: uri.hasPort ? uri.port : PostgresSettingsModel.defaultPort,
      database: part(uri.path.replaceFirst('/', '')),
      username: part(
        colon < 0 ? uri.userInfo : uri.userInfo.substring(0, colon),
      ),
    );
  }

  /// What a type with nothing to fill in says instead of its fields
  Widget _note(String text) => Text(
    text,
    style: app.styles.m.copyWith(color: app.colors.text.secondary),
  );

  Widget _label(String text) =>
      Text(text, style: app.styles.l.copyWith(fontWeight: FontWeight.w600));
}

/// Two or more choices in one control, like *Fields · Connection URL*
class _Segmented extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  const _Segmented({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(7);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: app.colors.surface.control,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          for (final (index, option) in options.indexed) ...[
            if (index > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                inMutuallyExclusiveGroup: true,
                checked: index == selected,
                child: Material(
                  color: index == selected
                      ? app.colors.primary.purple
                      : app.colors.neutral.transparent,
                  borderRadius: radius,
                  child: InkWell(
                    borderRadius: radius,
                    onTap: index == selected ? null : () => onChanged(index),
                    child: SizedBox(
                      height: 34,
                      child: Center(
                        child: Text(
                          option,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: app.styles.m.copyWith(
                            fontWeight: index == selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: index == selected
                                ? app.colors.neutral.white
                                : app.colors.neutral.grey3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// *Next*, and on the last step *Create source* / *Save changes*, disabled
/// while it is being tested or saved, or until the connection connects
class _NextButton extends StatelessWidget {
  final String title;

  /// null: waiting for a test that connects
  final VoidCallback? onPressed;

  const _NextButton({required this.title, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SourceFormCubit, SourceFormState>(
      builder: (context, state) {
        final loading = state is SourceFormProcessInProgressState;
        return PrimaryButton.primary(
          onPressed: state is SourceFormTestingState ? null : onPressed,
          isLoading: loading,
          title: loading ? app.intl.common.saving : title,
          color: app.colors.primary.primaryAction,
          h: 40,
          horizontalPadding: 20,
        );
      },
    );
  }
}
