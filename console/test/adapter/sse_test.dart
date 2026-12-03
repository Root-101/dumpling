import 'package:console/app_exporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the events of a stream cut anywhere', () async {
    final events = await parseSse(
      Stream.fromIterable([
        ':\n\nevent: hel',
        'lo\ndata: {"now":"2026-12-02T20:39:04.894Z"}\n',
        '\n: keep-alive\n\nevent: run\r\ndata: {"a":1,\r\ndata: "b":2}\r\n\r\n',
        'data:no name\n\nevent: cut\ndata: never ended',
      ]),
    ).toList();
    expect(events, [
      (event: 'hello', data: '{"now":"2026-12-02T20:39:04.894Z"}'),
      (event: 'run', data: '{"a":1,\n"b":2}'),
      (event: 'message', data: 'no name'),
    ]);
  });

  test('the clock of the service counts with its time', () {
    final clock = ServiceClock();
    expect(clock.now().difference(DateTime.now()).inSeconds, 0);
    clock.sync(DateTime.now().toUtc().subtract(const Duration(hours: 2)));
    expect(clock.now().difference(DateTime.now()).inMinutes, closeTo(-120, 1));
  });
}
