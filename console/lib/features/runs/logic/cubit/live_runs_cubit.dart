import 'dart:async';

import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Follows every run of the open workspace over one connection: each change
/// is a [LiveRunsChangedState] the run log, Backups and the canvas react to
/// on the bus. It also sets the clock of the service ([ServiceClock]).
///
/// A connection that drops is opened again, waiting longer each time; each
/// failed try is a [LiveRunsDownState], so a screen with a run in progress
/// asks the service instead
class LiveRunsCubit extends Cubit<LiveRunsState>
    with GlobalEventBusCommunication<LiveRunsState> {
  final AuthCubit auth;
  final RunsRepo repo;

  /// The wait before the first try again; it doubles up to [retryMax]
  final Duration retryFirst;
  final Duration retryMax;

  LiveRunsCubit({
    required this.auth,
    required this.repo,
    this.retryFirst = const Duration(seconds: 2),
    this.retryMax = const Duration(seconds: 30),
  }) : super(const LiveRunsInitialState()) {
    _wait = retryFirst;
    // signed in again after the session expired
    onBus<AuthLoggedInOkState>((_) {
      if (_workspace != null && _events == null) _open();
    });
  }

  String? _workspace;
  StreamSubscription<RunEvent>? _events;
  Timer? _retry;
  late Duration _wait;

  /// It dropped since the last greeting: what happened meanwhile is unknown
  bool _dropped = false;

  /// Follows [workspace] instead of the one before
  void follow(String workspace) {
    if (_workspace == workspace) return;
    _close();
    _workspace = workspace;
    _open();
  }

  /// Out of every workspace, and after signing out
  void stop() {
    if (_workspace == null) return;
    _close();
    emit(const LiveRunsInitialState());
  }

  void _close() {
    _workspace = null;
    _dropped = false;
    _wait = retryFirst;
    _retry?.cancel();
    _events?.cancel();
    _events = null;
  }

  void _open() {
    final workspace = _workspace;
    final token = auth.auth?.accessToken;
    if (workspace == null || token == null) return;
    _events = repo
        .events(workspace: workspace, token: token)
        .listen(
          (event) {
            app.clock.sync(event.now);
            _wait = retryFirst;
            if (event.run == null) {
              emit(LiveRunsConnectedState(workspace, again: _dropped));
              _dropped = false;
            } else {
              emit(LiveRunsChangedState(workspace, event));
            }
          },
          onError: (Object error) => _down(workspace, error),
          onDone: () => _down(workspace, null),
          cancelOnError: true,
        );
  }

  void _down(String workspace, Object? error) {
    if (_workspace != workspace) return;
    _events?.cancel();
    _events = null;
    _dropped = true;
    emit(LiveRunsDownState(workspace));
    // the session expired: as any other request; it opens again once signed in
    if (error is SseStatusException && error.status == 401) {
      return auth.expire();
    }
    _retry = Timer(_wait, _open);
    _wait = _wait * 2 > retryMax ? retryMax : _wait * 2;
  }

  @override
  Future<void> close() {
    _close();
    return super.close();
  }
}

abstract class LiveRunsState {
  const LiveRunsState();
}

final class LiveRunsInitialState extends LiveRunsState {
  const LiveRunsInitialState();
}

/// Public contract: the service greeted. [again]: after a drop, so what
/// ended meanwhile was missed (the lists reload)
final class LiveRunsConnectedState extends LiveRunsState {
  final String workspace;
  final bool again;

  const LiveRunsConnectedState(this.workspace, {required this.again});
}

/// Public contract: a run of [workspace] changed ([RunEvent.run] is never
/// null here)
final class LiveRunsChangedState extends LiveRunsState {
  final String workspace;
  final RunEvent event;

  const LiveRunsChangedState(this.workspace, this.event);

  RunModel get run => event.run!;
}

/// Public contract: the connection dropped, or a try to open it failed
final class LiveRunsDownState extends LiveRunsState {
  final String workspace;

  const LiveRunsDownState(this.workspace);
}
