import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The Activity of the open workspace: its 200 newest events, the search and
/// the filters over them, and the connection checks of the sources and
/// destinations whose detail was opened. It follows the workspace over one
/// connection: each new event goes on top, marked new.
///
/// A connection that drops is opened again, waiting longer each time; once
/// it greets again what was loaded is asked again (what happened meanwhile
/// was missed)
class ActivityCubit extends Cubit<ActivityState>
    with GlobalEventBusCommunication<ActivityState> {
  final AuthCubit auth;
  final ActivityRepo repo;

  /// The wait before the first try again; it doubles up to [retryMax]
  final Duration retryFirst;
  final Duration retryMax;

  /// The checks a detail shows
  static const int checksShown = 5;

  ActivityCubit({
    required this.auth,
    required this.repo,
    this.retryFirst = const Duration(seconds: 2),
    this.retryMax = const Duration(seconds: 30),
  }) : super(const ActivityInitialState()) {
    _wait = retryFirst;
    // signed in again after the session expired
    onBus<AuthLoggedInOkState>((_) {
      if (_followed != null && _events == null) _open();
    });
  }

  /// The service gives no refresh token: the one of the session, or none
  String? get _token => auth.auth?.accessToken;

  String? _followed;
  StreamSubscription<ActivityEvent?>? _events;
  Timer? _retry;
  late Duration _wait;
  bool _dropped = false;

  /// Follows [workspace] instead of the one before
  void follow(String workspace) {
    if (_followed == workspace) return;
    _close();
    _followed = workspace;
    _open();
  }

  /// Out of every workspace
  void stop() => _close();

  void _close() {
    _followed = null;
    _dropped = false;
    _wait = retryFirst;
    _retry?.cancel();
    _events?.cancel();
    _events = null;
  }

  void _open() {
    final workspace = _followed;
    final token = _token;
    if (workspace == null || token == null) return;
    _events = repo
        .events(workspace: workspace, token: token)
        .listen(
          (event) {
            _wait = retryFirst;
            if (event == null) {
              if (_dropped) _refresh(workspace);
              _dropped = false;
            } else {
              _live(workspace, event);
            }
          },
          onError: (Object error) => _down(workspace, error),
          onDone: () => _down(workspace, null),
          cancelOnError: true,
        );
  }

  void _down(String workspace, Object? error) {
    if (_followed != workspace) return;
    _events?.cancel();
    _events = null;
    _dropped = true;
    // the session expired: as any other request; it opens again once signed in
    if (error is SseStatusException && error.status == 401) return;
    _retry = Timer(_wait, _open);
    _wait = _wait * 2 > retryMax ? retryMax : _wait * 2;
  }

  /// A new event of the followed workspace: on top of the list once it is
  /// loaded, and of the checks of its subject when they are shown
  void _live(String workspace, ActivityEvent event) {
    final data = state.data;
    if (data.workspace != workspace) return;
    final checks = data.checks[event.subjectId];
    emit(
      ActivityChangedState(
        event,
        data: data._copy(
          events: data.loaded ? [event.asNew(), ...data.events] : null,
          checks: event.kind == EventKinds.check && checks != null
              ? {
                  ...data.checks,
                  event.subjectId: [
                    event,
                    ...checks,
                  ].take(checksShown).toList(),
                }
              : null,
        ),
      ),
    );
  }

  /// After a drop: the list and the checks shown, again
  Future<void> _refresh(String workspace) async {
    if (state.data.workspace != workspace) return;
    if (state.data.loaded) await load(workspace);
    for (final id in state.data.checks.keys.toList()) {
      await loadChecks(workspace, id);
    }
  }

  /// The events of [workspace]; another workspace starts from empty
  Future<void> load(String workspace) async {
    final data = _of(workspace);
    emit(ActivitySearchingState(data: data));
    try {
      final events = await repo.list(workspace: workspace, token: _token);
      if (state.data.workspace != workspace) return;
      emit(
        ActivitySearchOkState(
          data: state.data._copy(loaded: true, events: events),
        ),
      );
    } on Exception catch (e) {
      if (state.data.workspace != workspace) return;
      emit(
        ActivitySearchErrorState(ExceptionConverter.parse(e), data: state.data),
      );
    }
  }

  Future<void> reload() async {
    final workspace = state.data.workspace;
    if (workspace != null) await load(workspace);
  }

  /// The last connection checks of the source or destination [id], for its
  /// detail; it keeps them while new ones come
  Future<void> loadChecks(String workspace, String id) async {
    try {
      final checks = await repo.list(
        workspace: workspace,
        kind: EventKinds.check,
        subject: id,
        limit: checksShown,
        token: _token,
      );
      final data = _of(workspace);
      emit(
        ActivityChecksOkState(
          data: data._copy(checks: {...data.checks, id: checks}),
        ),
      );
    } on Exception {
      // the detail shows its last check instead
    }
  }

  ActivityData _of(String workspace) => state.data.workspace == workspace
      ? state.data
      : ActivityData.empty(workspace);

  /// By what, object or who, over the events already loaded
  void search(String query) =>
      emit(ActivitySearchOkState(data: state.data._copy(query: query)));

  /// Null: all of them
  void filterKind(String? kind) =>
      emit(ActivitySearchOkState(data: state.data._copy(kind: () => kind)));

  void filterActor(String? actor) =>
      emit(ActivitySearchOkState(data: state.data._copy(actor: () => actor)));

  void filterSubject(String? subject) => emit(
    ActivitySearchOkState(data: state.data._copy(subject: () => subject)),
  );

  void clearFilters() => emit(
    ActivitySearchOkState(
      data: state.data._copy(
        query: '',
        kind: () => null,
        actor: () => null,
        subject: () => null,
      ),
    ),
  );

  /// After signing out
  void reset() {
    _close();
    emit(const ActivityInitialState());
  }

  @override
  Future<void> close() {
    _close();
    return super.close();
  }
}

/// The loaded events, newest first, and what the search and the filters leave
/// ([visible], filled on every change). [checks]: the last connection checks
/// of each source or destination whose detail was opened, by its id
class ActivityData {
  final String? workspace;
  final bool loaded;
  final List<ActivityEvent> events;
  final Map<String, List<ActivityEvent>> checks;
  final String query;
  final String? kind;
  final String? actor;
  final String? subject;
  final List<ActivityEvent> visible;

  const ActivityData._({
    required this.workspace,
    required this.loaded,
    required this.events,
    required this.checks,
    required this.query,
    required this.kind,
    required this.actor,
    required this.subject,
    required this.visible,
  });

  const ActivityData.empty([String? workspace])
    : this._(
        workspace: workspace,
        loaded: false,
        events: const [],
        checks: const {},
        query: '',
        kind: null,
        actor: null,
        subject: null,
        visible: const [],
      );

  ActivityData _copy({
    bool? loaded,
    List<ActivityEvent>? events,
    Map<String, List<ActivityEvent>>? checks,
    String? query,
    String? Function()? kind,
    String? Function()? actor,
    String? Function()? subject,
  }) {
    final events_ = events ?? this.events;
    final query_ = query ?? this.query;
    final kind_ = kind == null ? this.kind : kind();
    final actor_ = actor == null ? this.actor : actor();
    final subject_ = subject == null ? this.subject : subject();
    final needle = query_.trim().toLowerCase();
    bool matches(ActivityEvent e) =>
        (kind_ == null || e.kind == kind_) &&
        (actor_ == null || e.actorKind == actor_) &&
        (subject_ == null || e.subjectType == subject_) &&
        (needle.isEmpty || EventLook.searchText(e).contains(needle));
    return ActivityData._(
      workspace: workspace,
      loaded: loaded ?? this.loaded,
      events: events_,
      checks: checks ?? this.checks,
      query: query_,
      kind: kind_,
      actor: actor_,
      subject: subject_,
      visible: events_.where(matches).toList(),
    );
  }

  /// How many filters are on (the search box apart)
  int get activeFilters =>
      [kind, actor, subject].where((f) => f != null).length;
}

abstract class ActivityState {
  /// The events of the open workspace, kept in every state
  final ActivityData data;

  const ActivityState({this.data = const ActivityData.empty()});
}

final class ActivityInitialState extends ActivityState {
  const ActivityInitialState();
}

final class ActivitySearchingState extends ActivityState {
  const ActivitySearchingState({required super.data});
}

final class ActivitySearchOkState extends ActivityState {
  const ActivitySearchOkState({required super.data});
}

final class ActivitySearchErrorState extends ActivityState {
  final GlobalException exception;

  const ActivitySearchErrorState(this.exception, {required super.data});
}

final class ActivityChecksOkState extends ActivityState {
  const ActivityChecksOkState({required super.data});
}

/// Public contract: [event] was just recorded in the followed workspace
final class ActivityChangedState extends ActivityState {
  final ActivityEvent event;

  const ActivityChangedState(this.event, {required super.data});
}
