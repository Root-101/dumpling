import 'dart:async';
import 'dart:io';

import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';
import 'package:service/dumpling.dart';

/// A plain text email through the SMTP server of the settings.
class EmailAlertDriver implements AlertDriver {
  /// To connect, and for each answer of the server.
  static const Duration timeout = Duration(seconds: 10);

  @override
  Future<void> send(
    AlertSettings settings,
    Map<String, String> secrets,
    AlertContent content,
  ) async {
    settings as EmailSettings;
    final host = settings.host!.trim();
    final server = SmtpServer(
      host,
      port: settings.portOrDefault,
      ssl: settings.mode == EmailSecurity.tls,
      // Without it the mail is not sent to a server that offers no STARTTLS
      allowInsecure: settings.mode == EmailSecurity.none,
      username: settings.user,
      password: secrets[EmailSettings.passwordKey],
    );
    final message = mailer.Message()
      ..from = mailer.Address(
        settings.from!.trim(),
        settings.senderName ?? EmailSettings.defaultFromName,
      )
      ..recipients.addAll(settings.recipients)
      ..subject = content.subject
      ..text = content.message;
    try {
      await mailer.send(message, server, timeout: timeout);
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
    } on mailer.SmtpUnsecureException {
      throw AlertException('$host does not offer an encrypted connection');
    } on mailer.MailerException catch (e) {
      // What the server answered; the password is never in it
      throw AlertException('$host: ${e.message}');
    }
  }
}
