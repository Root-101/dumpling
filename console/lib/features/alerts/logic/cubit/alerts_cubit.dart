import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The alerts of the open workspace: list, search, the filters, the order,
/// enable or disable, send a test and delete
class AlertsCubit extends Cubit<AlertsState>
    with GlobalEventBusCommunication<AlertsState> {
  final AuthCubit auth;
  final AlertsRepo repo;

  AlertsCubit({required this.auth, required this.repo})
    : super(const AlertsInitialState()) {
    // an alert saved in its form: a new one goes last, a changed one in place
    onBus<AlertFormProcessingOKState>(_saved);
  }

  /// The service gives no refresh token: the one of the session, or none
  String? get _token => auth.auth?.accessToken;

  /// The alerts of [workspace]; another workspace starts from empty
  Future<void> load(String workspace) async {
    final data = state.data.workspace == workspace
        ? state.data
        : AlertsData.empty(workspace);
    emit(AlertsSearchingState(data: data));
    try {
      final alerts = await repo.list(workspace: workspace, token: _token);
      // the answer of a workspace already left behind is dropped
      if (state.data.workspace != workspace) return;
      emit(
        AlertsSearchOkState(
          data: state.data._copy(loaded: true, alerts: alerts),
        ),
      );
    } on Exception catch (e) {
      if (state.data.workspace != workspace) return;
      emit(
        AlertsSearchErrorState(ExceptionConverter.parse(e), data: state.data),
      );
    }
  }

  Future<void> reload() async {
    final workspace = state.data.workspace;
    if (workspace != null) await load(workspace);
  }

  /// By name, type and where it sends, over the alerts already loaded
  void search(String query) => _show(state.data._copy(query: query));

  /// Null: every type
  void filterType(String? type) => _show(state.data._copy(type: () => type));

  /// Null: enabled or not
  void filterEnabled(bool? enabled) =>
      _show(state.data._copy(enabled: () => enabled));

  void clearFilters() =>
      _show(state.data._copy(query: '', type: () => null, enabled: () => null));

  void _show(AlertsData data) => emit(AlertsSearchOkState(data: data));

  void _saved(AlertFormProcessingOKState saved) {
    if (saved.workspace != state.data.workspace) return;
    final alert = saved.alert;
    final alerts = saved.created
        ? [...state.data.alerts, alert]
        : _replaced(alert);
    emit(AlertsSearchOkState(data: state.data._copy(alerts: alerts)));
  }

  List<AlertModel> _replaced(AlertModel alert) => [
    for (final a in state.data.alerts) a.id == alert.id ? alert : a,
  ];

  /// Turns [alert] on or off
  Future<void> setEnabled(AlertModel alert, bool enabled) async {
    emit(AlertsActingState(alert, data: state.data));
    try {
      final saved = await repo.setEnabled(
        workspace: state.data.workspace!,
        id: alert.id,
        enabled: enabled,
        token: _token,
      );
      emit(
        AlertsEnabledOkState(
          saved,
          data: state.data._copy(alerts: _replaced(saved)),
        ),
      );
    } on Exception catch (e) {
      emit(
        AlertsActingErrorState(ExceptionConverter.parse(e), data: state.data),
      );
    }
  }

  /// Sends the test message with [alert]; how it went stays as its last send
  Future<void> test(AlertModel alert) async {
    emit(AlertsActingState(alert, data: state.data));
    try {
      final send = await repo.testSaved(
        workspace: state.data.workspace!,
        id: alert.id,
        token: _token,
      );
      final tested = alert.copyWith(lastSend: send);
      emit(
        AlertsTestedState(
          tested,
          send,
          data: state.data._copy(alerts: _replaced(tested)),
        ),
      );
    } on Exception catch (e) {
      emit(
        AlertsActingErrorState(ExceptionConverter.parse(e), data: state.data),
      );
    }
  }

  Future<void> delete(AlertModel alert) async {
    emit(AlertsActingState(alert, data: state.data));
    try {
      await repo.delete(
        workspace: state.data.workspace!,
        id: alert.id,
        token: _token,
      );
      emit(
        AlertsDeletedOkState(
          alert,
          data: state.data._copy(
            alerts: [
              for (final a in state.data.alerts)
                if (a.id != alert.id) a,
            ],
          ),
        ),
      );
    } on Exception catch (e) {
      emit(
        AlertsActingErrorState(ExceptionConverter.parse(e), data: state.data),
      );
    }
  }

  /// Moves the alert at [from] to [to] (with no filter on, the list shown is
  /// the whole one) and saves the order; back as it was if that fails
  Future<void> reorder(int from, int to) async {
    final before = state.data;
    final alerts = reordered(before.alerts, from, to);
    emit(AlertsSearchOkState(data: before._copy(alerts: alerts)));
    try {
      await repo.reorder(
        workspace: before.workspace!,
        ids: [for (final a in alerts) a.id],
        token: _token,
      );
    } on Exception catch (e) {
      if (state.data.workspace != before.workspace) return;
      emit(AlertsActingErrorState(ExceptionConverter.parse(e), data: before));
    }
  }

  /// After signing out
  void reset() => emit(const AlertsInitialState());
}

/// The loaded alerts and what the search and the filters leave
/// ([visibleAlerts], filled on every change)
class AlertsData {
  final String? workspace;
  final bool loaded;
  final List<AlertModel> alerts;
  final String query;
  final String? type;
  final bool? enabled;
  final List<AlertModel> visibleAlerts;

  const AlertsData._({
    required this.workspace,
    required this.loaded,
    required this.alerts,
    required this.query,
    required this.type,
    required this.enabled,
    required this.visibleAlerts,
  });

  const AlertsData.empty([String? workspace])
    : this._(
        workspace: workspace,
        loaded: false,
        alerts: const [],
        query: '',
        type: null,
        enabled: null,
        visibleAlerts: const [],
      );

  AlertsData _copy({
    bool? loaded,
    List<AlertModel>? alerts,
    String? query,
    String? Function()? type,
    bool? Function()? enabled,
  }) {
    final next = AlertsData._(
      workspace: workspace,
      loaded: loaded ?? this.loaded,
      alerts: alerts ?? this.alerts,
      query: query ?? this.query,
      type: type == null ? this.type : type(),
      enabled: enabled == null ? this.enabled : enabled(),
      visibleAlerts: const [],
    );
    return AlertsData._(
      workspace: next.workspace,
      loaded: next.loaded,
      alerts: next.alerts,
      query: next.query,
      type: next.type,
      enabled: next.enabled,
      visibleAlerts: next.alerts.where(next.matches).toList(),
    );
  }

  /// Whether [alert] passes the search and every filter but [skip] (the
  /// filter counts each option with the others on)
  bool matches(AlertModel alert, {String? skip}) {
    final needle = query.trim().toLowerCase();
    return (needle.isEmpty ||
            '${alert.name} ${alert.type} ${alert.sendsTo}'
                .toLowerCase()
                .contains(needle)) &&
        (skip == 'type' || type == null || alert.type == type) &&
        (skip == 'enabled' || enabled == null || alert.enabled == enabled);
  }

  /// How many filters are on (the search box apart)
  int get activeFilters => [type, enabled].where((f) => f != null).length;

  /// The rows can be dragged only when they are all shown
  bool get filtered => activeFilters > 0 || query.trim().isNotEmpty;
}

abstract class AlertsState {
  /// The alerts of the open workspace, kept in every state
  final AlertsData data;

  const AlertsState({this.data = const AlertsData.empty()});
}

final class AlertsInitialState extends AlertsState {
  const AlertsInitialState();
}

//----------------- search -----------------\\
final class AlertsSearchingState extends AlertsState {
  const AlertsSearchingState({required super.data});
}

final class AlertsSearchOkState extends AlertsState {
  const AlertsSearchOkState({required super.data});
}

final class AlertsSearchErrorState extends AlertsState {
  final GlobalException exception;

  const AlertsSearchErrorState(this.exception, {required super.data});
}

//----------------- an action on one alert -----------------\\
/// Enabling, disabling, testing or deleting [alert]
final class AlertsActingState extends AlertsState {
  final AlertModel alert;

  const AlertsActingState(this.alert, {required super.data});
}

final class AlertsEnabledOkState extends AlertsState {
  final AlertModel alert;

  const AlertsEnabledOkState(this.alert, {required super.data});
}

/// The test was sent, or not: [send] says which
final class AlertsTestedState extends AlertsState {
  final AlertModel alert;
  final AlertSendModel send;

  const AlertsTestedState(this.alert, this.send, {required super.data});
}

final class AlertsDeletedOkState extends AlertsState {
  final AlertModel alert;

  const AlertsDeletedOkState(this.alert, {required super.data});
}

/// The action, or saving the order (shown before it is saved), failed
final class AlertsActingErrorState extends AlertsState {
  final GlobalException exception;

  const AlertsActingErrorState(this.exception, {required super.data});
}
