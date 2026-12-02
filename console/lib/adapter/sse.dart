/// An event of a Server-Sent Events stream: its name (`message` when the
/// service gives none) and its data
typedef SseEvent = ({String event, String data});

/// A stream that the service refused ([status]: 401, 404…)
class SseStatusException implements Exception {
  final int status;

  const SseStatusException(this.status);

  @override
  String toString() => 'SseStatusException($status)';
}

/// The events in [chunks], the text of a `text/event-stream` as it arrives,
/// cut anywhere. Comments (`: …`, what keeps the connection open) and the
/// fields other than `event` and `data` are dropped
Stream<SseEvent> parseSse(Stream<String> chunks) async* {
  var event = 'message';
  final data = <String>[];
  var rest = '';
  await for (final chunk in chunks) {
    final lines = (rest + chunk).split('\n');
    rest = lines.removeLast();
    for (var line in lines) {
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      if (line.isEmpty) {
        if (data.isNotEmpty) yield (event: event, data: data.join('\n'));
        event = 'message';
        data.clear();
      } else if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        final value = line.substring(5);
        data.add(value.startsWith(' ') ? value.substring(1) : value);
      }
    }
  }
}
