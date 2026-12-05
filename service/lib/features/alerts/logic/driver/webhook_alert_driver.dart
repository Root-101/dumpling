import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:service/dumpling.dart';

/// A POST of a JSON: what happened ([AlertContent.data]) and the message, as
/// `text` (Slack) and `content` (Discord).
class WebhookAlertDriver implements AlertDriver {
  /// To connect and to get the status of the answer.
  static const Duration timeout = Duration(seconds: 10);

  @override
  Future<void> send(
    AlertSettings settings,
    Map<String, String> secrets,
    AlertContent content,
  ) async {
    final uri = WebhookSettings.parse(secrets[WebhookSettings.urlKey]!)!;
    final host = uri.host;
    final client = HttpClient()..connectionTimeout = timeout;
    final int status;
    try {
      final request = await client.postUrl(uri).timeout(timeout);
      // A redirect could lead anywhere, with the body
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Dumpling/$dumplingVersion',
      );
      final body = utf8.encode(
        jsonEncode({
          ...content.data,
          'text': content.message,
          'content': content.message,
        }),
      );
      // With its length: not every receiver reads a chunked body
      request.contentLength = body.length;
      request.add(body);
      // Only the status: the body of the answer is never read
      status = (await request.close().timeout(timeout)).statusCode;
    } on TimeoutException {
      throw AlertException(
        'No answer from $host in ${timeout.inSeconds} s',
        transient: true,
      );
    } on SocketException catch (e) {
      throw AlertException(
        'Could not connect to $host: ${e.osError?.message ?? e.message}',
        transient: true,
      );
    } on TlsException catch (e) {
      throw AlertException('TLS error with $host: ${e.message}');
    } on HttpException catch (e) {
      // Its toString has the URL: only the message
      throw AlertException('HTTP error with $host: ${e.message}');
    } finally {
      client.close(force: true);
    }
    if (status < 200 || status >= 300) {
      throw AlertException(
        '$host answered HTTP $status',
        transient: status == 429 || status >= 500,
      );
    }
  }
}
