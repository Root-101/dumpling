import 'package:console/app_exporter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AlertFormNavigator {
  /// Opens the dialog with its own [AlertFormCubit]. With [alert] it edits it
  Future<void> open(
    BuildContext context, {
    required String workspace,
    AlertModel? alert,
  }) async {
    final formCubit = AlertFormCubit(
      auth: app.di.find(),
      repo: app.di.find(),
      workspace: workspace,
      alertId: alert?.id,
    );

    await StepsDialogTemplate.show(
      context: context,
      dialog: BlocProvider.value(
        value: formCubit,
        child: AlertForm(alert: alert),
      ),
    );
    await formCubit.close();
  }
}

/// Dialog of an alert in three steps: its name and type, where it goes with
/// the test of that (sent by the service), and what it says
class AlertForm extends StatefulWidget {
  static final AlertFormNavigator navigator = AlertFormNavigator();

  /// Id of the dialog's [LoadingOverlay]
  static const String loadingId = 'alert-form';

  /// What a template can name in braces, as the service knows them
  static const List<String> placeholders = [
    'workspace',
    'config',
    'source',
    'destination',
    'error',
    'run_id',
    'started_at',
    'duration',
  ];

  /// What the service sends when the template is left empty
  static const String defaultSubject = 'Backup failed: {config}';
  static const String defaultMessage =
      'Backup failed: {config} ({source} → {destination}) · {error}';

  /// [template] with example data of a run, as the preview shows it
  static String preview(String template, {required String workspace}) {
    final values = {
      'workspace': workspace,
      'config': 'Nightly full',
      'source': 'orders-db',
      'destination': 'bucket-backups',
      'error': app.intl.alerts.exampleError,
      'run_id': 'run_nxp6zspfy62edr5k',
      'started_at': '2026-12-04T03:00:00.000Z',
      'duration': '12 s',
    };
    return template.replaceAllMapped(
      RegExp(r'\{(\w+)\}'),
      (m) => values[m.group(1)] ?? m.group(0)!,
    );
  }

  /// [value] with `{name}` where its cursor is (over what is selected), or
  /// at the end of a message that was never clicked; the cursor after it.
  static TextEditingValue insert(TextEditingValue value, String name) {
    final at = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    return TextEditingValue(
      text: value.text.replaceRange(at.start, at.end, '{$name}'),
      selection: TextSelection.collapsed(offset: at.start + name.length + 2),
    );
  }

  final AlertModel? alert;

  const AlertForm({this.alert, super.key});

  @override
  State<AlertForm> createState() => _AlertFormState();
}

class _AlertFormState extends State<AlertForm> {
  static const int _nameMaxLength = 64;
  static const int _lastStep = 2;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fromController = TextEditingController();
  final _fromNameController = TextEditingController();
  final _toController = TextEditingController();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  /// 0: name and type, 1: where it goes and the test, 2: what it says
  int _step = 0;

  String _type = AlertTypes.webhook;
  String _security = EmailSecurity.starttls;

  /// How the last test of the form went; a change of the connection clears it
  AlertSendModel? _send;

  /// Editing: whether the connection is no longer the saved one, which
  /// needs no new test
  bool _touched = false;

  /// After the first submit attempt it validates on every change
  bool _submitted = false;

  /// API errors per field; cleared when that field is edited
  Map<String, String> _serverErrors = const {};

  /// API error that doesn't belong to a field
  String? _formError;

  late final AlertFormCubit cubit = context.read<AlertFormCubit>();

  bool get _editing => widget.alert != null;

  bool get _email => _type == AlertTypes.email;

  @override
  void initState() {
    super.initState();
    final alert = widget.alert;
    if (alert == null) return;
    final settings = alert.settings;
    _type = alert.type;
    _nameController.text = alert.name;
    _messageController.text = settings['message'] as String? ?? '';
    if (alert.isEmail) {
      _hostController.text = alert.host;
      _portController.text = '${settings['port'] ?? ''}';
      _security = settings['security'] as String? ?? EmailSecurity.starttls;
      _usernameController.text = settings['username'] as String? ?? '';
      _fromController.text = settings['from'] as String? ?? '';
      _fromNameController.text = settings['from_name'] as String? ?? '';
      _toController.text = alert.recipients.join(', ');
      _subjectController.text = settings['subject'] as String? ?? '';
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _urlController,
      _hostController,
      _portController,
      _usernameController,
      _passwordController,
      _fromController,
      _fromNameController,
      _toController,
      _subjectController,
      _messageController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> get _recipients => [
    for (final address in _toController.text.split(RegExp(r'[,;\s]+')))
      if (address.trim().isNotEmpty) address.trim(),
  ];

  AlertFormModel _draft() => AlertFormModel(
    name: _nameController.text.trim(),
    type: _type,
    url: _urlController.text.trim(),
    host: _hostController.text.trim(),
    port: int.tryParse(_portController.text.trim()),
    security: _security,
    username: _usernameController.text.trim(),
    password: _passwordController.text,
    from: _fromController.text.trim(),
    fromName: _fromNameController.text,
    to: _recipients,
    subject: _subjectController.text,
    message: _messageController.text,
  );

  bool _validate() {
    if (!_submitted) setState(() => _submitted = true);
    return _formKey.currentState?.validate() ?? false;
  }

  bool get _busy =>
      cubit.state is AlertFormProcessInProgressState ||
      cubit.state is AlertFormTestingState;

  /// The saved connection, as it was: its test is the one already passed
  bool get _unchanged => _editing && !_touched;

  /// The connection step waits for a test that was sent
  bool get _blocked => _step == 1 && !_unchanged && !(_send?.sent ?? false);

  /// *Next* checks the fields of the step on screen; on the last one it saves
  void _next() {
    if (_busy || !_validate() || _blocked) return;
    if (_step == _lastStep) {
      cubit.save(_draft());
      return;
    }
    setState(() {
      _step++;
      // the next step validates once its own Next is pressed
      _submitted = false;
    });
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

  /// A change of the connection makes the last test stale; any change clears
  /// the API error of [field]
  void _changed(String field) {
    setState(() {
      if (!AlertFormField.content.contains(field)) {
        _send = null;
        _touched = true;
      }
      if (_serverErrors.containsKey(field)) {
        _serverErrors = {..._serverErrors}..remove(field);
      }
    });
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? app.intl.common.required : null;

  static bool _isEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  static bool _isUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        const ['http', 'https'].contains(uri.scheme) &&
        uri.host.isNotEmpty;
  }

  /// The step of the first field the service refused
  static int _stepOf(Iterable<String> fields) {
    if (fields.contains(AlertFormField.name) ||
        fields.contains(AlertFormField.type)) {
      return 0;
    }
    return fields.every(
          (f) => f == AlertFormField.subject || f == AlertFormField.message,
        )
        ? 2
        : 1;
  }

  @override
  Widget build(BuildContext context) {
    final t = app.intl.alerts;
    return BlocListener<AlertFormCubit, AlertFormState>(
      listener: (context, state) {
        if (state is AlertFormProcessInProgressState) {
          app.loading.show(id: AlertForm.loadingId);
        } else {
          app.loading.hide(id: AlertForm.loadingId);
        }
        if (state is AlertFormTestedState) {
          setState(() {
            _send = state.send;
            _formError = null;
          });
        }
        if (state is AlertFormProcessingErrorState ||
            state is AlertFormTestingErrorState) {
          setState(() {
            _serverErrors = const {};
            _formError = switch (state) {
              AlertFormProcessingErrorState(:final exception) ||
              AlertFormTestingErrorState(
                :final exception,
              ) => exception.intlMessage,
              _ => null,
            };
          });
        }
        if (state is AlertFormValidationErrorState) {
          setState(() {
            _serverErrors = state.failValidations;
            _formError = null;
            // back to the step of the field the service refused
            _step = _stepOf(state.failValidations.keys);
          });
        }
        if (state is AlertFormProcessingOKState) {
          Navigator.of(context).pop();
          app.snack.showSuccess(
            message: _editing
                ? t.saved(name: state.alert.name)
                : t.created(name: state.alert.name),
            context: app.context,
          );
        }
      },
      child: StepsDialogTemplate(
        title: _editing ? t.editTitle : t.newTitle,
        description: t.formDescription,
        icon: app.assets.icons.navigation.alerts,
        loadingId: AlertForm.loadingId,
        fullHeight: true,
        steps: [t.stepType, t.stepConnection, t.stepMessage],
        current: _step,
        blockedNote: _blocked ? t.testToContinue : null,
        actions: [
          PrimaryButton.secondary(
            onPressed: _back,
            title: _step == 0 ? app.intl.common.cancel : app.intl.common.back,
            h: 40,
            horizontalPadding: 16,
          ),
          BlocBuilder<AlertFormCubit, AlertFormState>(
            builder: (context, state) {
              final loading = state is AlertFormProcessInProgressState;
              return PrimaryButton.primary(
                onPressed: _blocked || state is AlertFormTestingState
                    ? null
                    : _next,
                isLoading: loading,
                title: loading
                    ? app.intl.common.saving
                    : _step < _lastStep
                    ? app.intl.common.next
                    : _editing
                    ? app.intl.common.saveChanges
                    : t.createButton,
                color: app.colors.primary.primaryAction,
                h: 40,
                horizontalPadding: 20,
              );
            },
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
                0 => _buildNameAndType(),
                1 => [
                  _buildSummary(full: false),
                  const StepDivider(),
                  if (_email)
                    Row(
                      children: [
                        Flexible(child: StepTitle(t.emailTitle)),
                        const SizedBox(width: 4),
                        _buildMailServices(),
                      ],
                    )
                  else
                    StepTitle(t.webhookTitle),
                  app.dimensions.padding.l.gap(),
                  ...(_email ? _buildEmail() : _buildWebhook()),
                  app.dimensions.padding.xl.gap(),
                  _buildTest(),
                  app.dimensions.padding.s.gap(),
                  Text(
                    t.testIdle,
                    style: app.styles.s.copyWith(
                      color: app.colors.text.secondary,
                    ),
                  ),
                ],
                _ => [
                  _buildSummary(),
                  const StepDivider(),
                  StepTitle(t.messageTitle),
                  app.dimensions.padding.l.gap(),
                  ..._buildMessage(),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  String get _sendsTo {
    if (_email) {
      final to = _recipients;
      if (to.isEmpty) return '—';
      return to.length == 1 ? to.first : '${to.first} +${to.length - 1}';
    }
    final typed = Uri.tryParse(_urlController.text.trim())?.host ?? '';
    final host = typed.isEmpty ? widget.alert?.host ?? '' : typed;
    return host.isEmpty ? '—' : host;
  }

  Widget _buildSummary({bool full = true}) {
    final t = app.intl.alerts;
    final name = _nameController.text.trim();
    final nameCell = SummaryCell(
      label: t.name,
      value: name.isEmpty ? '—' : name,
    );
    final typeCell = SummaryCell(
      label: t.columnType,
      value: AlertTypeLook.labelOf(_type),
    );
    return StepSummary(
      full
          ? [
              nameCell,
              typeCell,
              SummaryCell(label: t.columnSendsTo, value: _sendsTo),
            ]
          : [typeCell, nameCell],
    );
  }

  List<Widget> _buildNameAndType() {
    final t = app.intl.alerts;
    final gap = app.dimensions.padding.sm;
    return [
      AppFormInput(
        controller: _nameController,
        label: t.name,
        hint: t.nameHint,
        helperText: t.nameHelp,
        autofocus: !_editing,
        maxLength: _nameMaxLength,
        errorText: _serverErrors[AlertFormField.name],
        validator: _required,
        onChange: (_) => _changed(AlertFormField.name),
        onSubmitted: (_) => _next(),
      ),
      app.dimensions.padding.l.gap(),
      StepTitle(t.typeTitle),
      app.dimensions.padding.m.gap(),
      // both tiles as tall as the one whose description takes two lines
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, type) in AlertTypes.all.indexed) ...[
              if (index > 0) gap.gap(),
              Expanded(
                child: TypeTile(
                  look: AlertTypeLook.lookOf(type),
                  label: AlertTypeLook.labelOf(type),
                  sub: AlertTypeLook.subOf(type),
                  selected: type == _type,
                  enabled: true,
                  onTap: () {
                    if (type == _type) return;
                    setState(() => _type = type);
                    _changed(AlertFormField.type);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  /// Editing the saved type, an empty secret keeps the saved one
  bool get _keepsSecret => _editing && widget.alert!.type == _type;

  List<Widget> _buildWebhook() {
    final t = app.intl.alerts;
    return [
      AppFormPasswordInput(
        controller: _urlController,
        label: t.url,
        hint: _keepsSecret ? t.savedKeep : 'https://hooks.slack.com/services/…',
        helperText: t.urlHelp,
        errorText: _serverErrors[AlertFormField.url],
        validator: (v) {
          if (v == null || v.trim().isEmpty) {
            return _keepsSecret ? null : app.intl.common.required;
          }
          return _isUrl(v) ? null : t.urlInvalid;
        },
        onChange: (_) => _changed(AlertFormField.url),
        onSubmitted: (_) => _test(),
      ),
      app.dimensions.padding.m.gap(),
      Text(
        t.webhookNote,
        style: app.styles.s.copyWith(color: app.colors.text.secondary),
      ),
    ];
  }

  /// Name, host, port and security of the mail services most used
  static const List<(String, String, int, String)> mailServices = [
    ('Gmail', 'smtp.gmail.com', 587, EmailSecurity.starttls),
    ('Outlook.com', 'smtp-mail.outlook.com', 587, EmailSecurity.starttls),
    ('Microsoft 365', 'smtp.office365.com', 587, EmailSecurity.starttls),
    ('Yahoo Mail', 'smtp.mail.yahoo.com', 465, EmailSecurity.tls),
    ('iCloud Mail', 'smtp.mail.me.com', 587, EmailSecurity.starttls),
    ('Zoho Mail', 'smtp.zoho.com', 465, EmailSecurity.tls),
  ];

  /// The menu of the title: picking one of [mailServices] fills in its host,
  /// port and security
  Widget _buildMailServices() {
    final t = app.intl.alerts;
    final text = app.styles.s.copyWith(color: app.colors.neutral.grey2);
    // no square of ink under the pointer: the icon alone, as the other infos
    return Theme(
      data: Theme.of(context).copyWith(
        hoverColor: app.colors.neutral.transparent,
        highlightColor: app.colors.neutral.transparent,
        splashColor: app.colors.neutral.transparent,
      ),
      child: PopupMenuButton<(String, String, int, String)>(
        tooltip: t.mailServices,
        borderRadius: BorderRadius.circular(6),
        color: app.colors.primary.backgroundForm,
        elevation: 8,
        constraints: const BoxConstraints(minWidth: 440, maxWidth: 440),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: app.colors.neutral.grey5),
        ),
        onSelected: (service) {
          final (_, host, port, security) = service;
          _hostController.text = host;
          _portController.text = '$port';
          _security = security;
          for (final field in [
            AlertFormField.host,
            AlertFormField.port,
            AlertFormField.security,
          ]) {
            _changed(field);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            enabled: false,
            height: 36,
            child: Text(
              t.mailServices,
              style: app.styles.m.copyWith(
                color: app.colors.neutral.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final service in mailServices)
            PopupMenuItem(
              value: service,
              height: 34,
              child: _MailServiceRow(service),
            ),
          PopupMenuItem(
            enabled: false,
            height: 40,
            child: Text(
              t.mailServicesNote,
              style: text.copyWith(color: app.colors.neutral.grey4),
            ),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: app.assets.icons.actions.info.build(
            size: 15,
            color: app.colors.neutral.grey4,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildEmail() {
    final t = app.intl.alerts;
    final gap = app.dimensions.padding.sm;
    final hasUser = _usernameController.text.trim().isNotEmpty;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AppFormInput(
              controller: _hostController,
              label: t.host,
              hint: 'smtp.example.com',
              errorText: _serverErrors[AlertFormField.host],
              validator: _required,
              onChange: (_) => _changed(AlertFormField.host),
              onSubmitted: (_) => _test(),
            ),
          ),
          gap.gap(),
          SizedBox(
            width: 104,
            child: AppFormInput(
              controller: _portController,
              label: t.port,
              hint: '${EmailSecurity.portOf(_security)}',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              errorText: _serverErrors[AlertFormField.port],
              validator: (v) {
                final port = int.tryParse(v?.trim() ?? '');
                return v == null ||
                        v.trim().isEmpty ||
                        (port != null && port >= 1 && port <= 65535)
                    ? null
                    : t.portInvalid;
              },
              onChange: (_) => _changed(AlertFormField.port),
              onSubmitted: (_) => _test(),
            ),
          ),
          gap.gap(),
          SizedBox(
            width: 254,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.security,
                  style: app.styles.l.copyWith(fontWeight: FontWeight.w600),
                ),
                app.dimensions.padding.s.gap(),
                AppSegmented<String>(
                  values: EmailSecurity.all,
                  labelOf: (security) => switch (security) {
                    EmailSecurity.tls => t.securityTls,
                    EmailSecurity.none => t.securityNone,
                    _ => t.securityStarttls,
                  },
                  value: _security,
                  // as tall as the fields beside it
                  height: AppFormInput.boxHeight(context),
                  onChanged: (security) {
                    setState(() => _security = security);
                    _changed(AlertFormField.security);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      if (_serverErrors[AlertFormField.security] case final error?)
        Text(
          error,
          style: app.styles.s.copyWith(color: app.colors.primary.error),
        )
      else if (_security == EmailSecurity.none)
        AppFieldWarning(t.noneWarning)
      else
        Text(
          _security == EmailSecurity.tls ? t.tlsHelp : t.starttlsHelp,
          style: app.styles.s.copyWith(color: app.colors.text.secondary),
        ),
      app.dimensions.padding.xxl.gap(),
      StepTitle(t.credentialsTitle),
      app.dimensions.padding.m.gap(),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AppFormInput(
              controller: _usernameController,
              label: t.username,
              hint: 'alerts@example.com',
              errorText: _serverErrors[AlertFormField.username],
              onChange: (_) => _changed(AlertFormField.username),
              onSubmitted: (_) => _test(),
            ),
          ),
          gap.gap(),
          Expanded(
            child: AppFormPasswordInput(
              controller: _passwordController,
              label: t.password,
              hint: _keepsSecret ? t.savedKeep : null,
              info: t.passwordHelp,
              errorText: _serverErrors[AlertFormField.password],
              // only a server that asks for a sign-in has one
              validator: hasUser && !_keepsSecret ? _required : null,
              onChange: (_) => _changed(AlertFormField.password),
              onSubmitted: (_) => _test(),
            ),
          ),
        ],
      ),
      app.dimensions.padding.xxl.gap(),
      StepTitle(t.senderTitle),
      app.dimensions.padding.m.gap(),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AppFormInput(
              controller: _fromController,
              label: t.from,
              hint: 'dumpling@example.com',
              errorText: _serverErrors[AlertFormField.from],
              validator: (v) =>
                  _required(v) ?? (_isEmail(v!.trim()) ? null : t.emailInvalid),
              onChange: (_) => _changed(AlertFormField.from),
              onSubmitted: (_) => _test(),
            ),
          ),
          gap.gap(),
          Expanded(
            child: AppFormInput(
              controller: _fromNameController,
              label: t.fromName,
              hint: 'Dumpling',
              maxLength: 100,
              errorText: _serverErrors[AlertFormField.fromName],
              onChange: (_) => _changed(AlertFormField.fromName),
              onSubmitted: (_) => _test(),
            ),
          ),
        ],
      ),
      // the line under From, kept for its error, is the gap
      AppFormInput(
        controller: _toController,
        label: t.to,
        hint: 'ops@example.com, dba@example.com',
        info: t.toHelp,
        // the service names the one that is wrong: `settings.to[1]`
        errorText: _serverErrors.entries
            .where((e) => e.key.startsWith(AlertFormField.to))
            .firstOrNull
            ?.value,
        validator: (v) =>
            _required(v) ??
            (_recipients.every(_isEmail) ? null : t.emailInvalid),
        onChange: (_) {
          _serverErrors = {
            for (final e in _serverErrors.entries)
              if (!e.key.startsWith(AlertFormField.to)) e.key: e.value,
          };
          _changed(AlertFormField.to);
        },
        onSubmitted: (_) => _test(),
      ),
    ];
  }

  /// The *Send test* box: what the last test of the form did, and its button
  Widget _buildTest() {
    final t = app.intl.alerts;
    final colors = app.colors;
    final icons = app.assets.icons.actions;
    return BlocBuilder<AlertFormCubit, AlertFormState>(
      builder: (context, state) {
        final testing = state is AlertFormTestingState;
        final send = testing ? null : _send;
        final host = _email ? _hostController.text.trim() : _sendsTo;
        final (color, icon, title, sub) = testing
            ? (colors.status.running, null, t.sending, host)
            : send == null
            ? (
                colors.neutral.grey3,
                icons.info,
                _unchanged ? t.notChanged : t.notTestedYet,
                '',
              )
            : send.sent
            ? (colors.status.success, icons.check, t.sent, t.testOk(host: host))
            : (
                colors.status.error,
                icons.close,
                t.testFailedTitle,
                send.message ?? '',
              );
        final tinted = testing || send != null;
        return Container(
          padding: EdgeInsets.all(app.dimensions.padding.m),
          decoration: BoxDecoration(
            color: tinted
                ? color.withValues(alpha: 0.08)
                : colors.primary.background2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: tinted
                  ? color.withValues(alpha: 0.4)
                  : colors.neutral.grey5,
            ),
          ),
          child: Row(
            children: [
              icon == null
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  : icon.build(size: 18, color: color),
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
                        style: app.styles.s.copyWith(
                          color: colors.neutral.grey3,
                        ),
                      ),
                  ],
                ),
              ),
              app.dimensions.padding.m.gap(),
              PrimaryButton.secondary(
                onPressed: testing ? null : _test,
                title: testing
                    ? t.sending
                    : _send == null
                    ? t.sendTest
                    : t.sendAgain,
                icon: icons.send,
                color: colors.surface.control,
                h: 36,
                horizontalPadding: 14,
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildMessage() {
    final t = app.intl.alerts;
    final colors = app.colors;
    final workspace = cubit.workspace;
    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();
    final mono = AppText.mono.copyWith(fontSize: 12);
    return [
      if (_email) ...[
        AppFormInput(
          controller: _subjectController,
          label: t.subject,
          hint: AlertForm.defaultSubject,
          maxLength: 200,
          showCounter: false,
          errorText: _serverErrors[AlertFormField.subject],
          onChange: (_) => _changed(AlertFormField.subject),
        ),
        app.dimensions.padding.l.gap(),
      ],
      AppFormInput(
        controller: _messageController,
        label: t.message,
        hint: AlertForm.defaultMessage,
        helperText: _email ? t.messageHelpEmail : t.messageHelp,
        minLines: 3,
        maxLines: 6,
        maxLength: 2000,
        showCounter: false,
        keyboardType: TextInputType.multiline,
        errorText: _serverErrors[AlertFormField.message],
        onChange: (_) => _changed(AlertFormField.message),
      ),
      app.dimensions.padding.s.gap(),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final name in AlertForm.placeholders)
            Tooltip(
              message: app.intl.common.add,
              child: InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  _messageController.value = AlertForm.insert(
                    _messageController.value,
                    name,
                  );
                  _changed(AlertFormField.message);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface.control,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '{$name}',
                    style: mono.copyWith(color: colors.neutral.grey3),
                  ),
                ),
              ),
            ),
        ],
      ),
      app.dimensions.padding.l.gap(),
      Container(
        padding: EdgeInsets.all(app.dimensions.padding.m),
        decoration: BoxDecoration(
          color: colors.primary.background2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.neutral.grey5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              t.preview,
              style: app.styles.s.copyWith(color: colors.neutral.grey4),
            ),
            if (_email)
              Text(
                AlertForm.preview(
                  subject.isEmpty ? AlertForm.defaultSubject : subject,
                  workspace: workspace,
                ),
                style: mono.copyWith(fontWeight: FontWeight.w700),
              ),
            Text(
              AlertForm.preview(
                message.isEmpty ? AlertForm.defaultMessage : message,
                workspace: workspace,
              ),
              style: mono,
            ),
          ],
        ),
      ),
    ];
  }
}

/// A mail service in the menu of the title: bold under the pointer
class _MailServiceRow extends StatefulWidget {
  final (String, String, int, String) service;

  const _MailServiceRow(this.service);

  @override
  State<_MailServiceRow> createState() => _MailServiceRowState();
}

class _MailServiceRowState extends State<_MailServiceRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = app.intl.alerts;
    final (name, host, port, security) = widget.service;
    final text = app.styles.s.copyWith(
      color: app.colors.neutral.grey2,
      fontWeight: _hovered ? FontWeight.w700 : null,
    );
    final mono = text.copyWith(fontFamily: AppText.monoFamily);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(
              name,
              style: text.copyWith(
                color: app.colors.neutral.white,
                fontWeight: _hovered ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text(host, style: mono)),
          SizedBox(width: 40, child: Text('$port', style: mono)),
          SizedBox(
            width: 72,
            child: Text(
              security == EmailSecurity.tls
                  ? t.securityTls
                  : t.securityStarttls,
              style: text,
            ),
          ),
        ],
      ),
    );
  }
}
