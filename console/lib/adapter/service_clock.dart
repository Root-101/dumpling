/// The time of the service, which may not be the one of this browser: the
/// countdowns and the "5 min ago" count with it. Until the service says its
/// time ([sync]), the clock of the browser
class ServiceClock {
  Duration _ahead = Duration.zero;

  /// [serviceNow]: what the service just said its time is
  void sync(DateTime serviceNow) =>
      _ahead = serviceNow.difference(DateTime.now());

  DateTime now() => DateTime.now().add(_ahead);
}
