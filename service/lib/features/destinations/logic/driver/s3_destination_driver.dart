import 'dart:math';

import 'package:service/dumpling.dart';

class S3DestinationDriver implements DestinationDriver {
  static final Random _random = Random.secure();

  /// Starts a multipart upload in each folder and aborts it: it proves the
  /// keys, the bucket and the write permission there (`s3:PutObject` and
  /// `s3:AbortMultipartUpload`, the only ones a backup needs), and no object
  /// is ever created. Then it deletes an object that doesn't exist
  /// (`s3:DeleteObject`, for the retention: S3 refuses it before looking for
  /// the object) and reads the first byte of [readKey] (`s3:GetObject`, for a
  /// download: only a real object tells a missing permission from a missing
  /// object).
  @override
  Future<ConnectionCheck> testConnection(
    DestinationSettings settings,
    Map<String, String> secrets,
    List<String> folders, {
    String? readKey,
  }) async {
    final watch = Stopwatch()..start();
    final client = _client(settings, secrets);

    ConnectionCheck result(
      CheckStatus status, {
      String? message,
      CheckPermission? canDelete,
      CheckPermission? canRead,
    }) => ConnectionCheck(
      status: status,
      message: message,
      durationMs: watch.elapsedMilliseconds,
      checkedAt: utcNow(),
      canDelete: canDelete,
      canRead: canRead,
    );

    final name = '.dumpling-check-${_random.nextInt(1 << 32)}';
    for (final folder in folders.isEmpty ? const [''] : folders) {
      final key = folder.isEmpty ? name : '$folder/$name';
      try {
        final uploadId = await client.createMultipartUpload(key);
        await client.abortMultipartUpload(key, uploadId);
      } on S3ClientException catch (e) {
        // The folder that failed, for the console to point at
        return result(
          CheckStatus.failed,
          message: folder.isEmpty ? '$e' : '$folder: $e',
        );
      }
    }
    final first = folders.isEmpty ? name : '${folders.first}/$name';
    return result(
      CheckStatus.connected,
      canDelete: await _permission(() => client.deleteObject(first)),
      canRead: readKey == null
          ? CheckPermission.unknown
          : await _permission(() => client.readFirstByte(readKey)),
    );
  }

  @override
  Future<CheckPermission> canRead(
    DestinationSettings settings,
    Map<String, String> secrets,
    String objectKey,
  ) => _permission(() => _client(settings, secrets).readFirstByte(objectKey));

  /// Allowed when [call] works, denied on a 403, unknown on anything else (the
  /// network, an object that is gone).
  static Future<CheckPermission> _permission(
    Future<void> Function() call,
  ) async {
    try {
      await call();
      return CheckPermission.allowed;
    } on S3ClientException catch (e) {
      return e.status == 403 ? CheckPermission.denied : CheckPermission.unknown;
    }
  }

  @override
  Future<void> delete(
    DestinationSettings settings,
    Map<String, String> secrets,
    String objectKey,
  ) => _client(settings, secrets).deleteObject(objectKey);

  @override
  Future<({Stream<List<int>> data, int? length})> download(
    DestinationSettings settings,
    Map<String, String> secrets,
    String objectKey,
  ) => _client(settings, secrets).getObject(objectKey);

  @override
  Future<int> upload(
    DestinationSettings settings,
    Map<String, String> secrets,
    String? folder,
    String key,
    Stream<List<int>> data, {
    void Function(int bytes)? onProgress,
    void Function(Map<String, String> pending)? onPending,
  }) {
    final objectKey = this.objectKey(folder, key);
    return S3Uploader(_client(settings, secrets)).upload(
      objectKey,
      data,
      onProgress: onProgress,
      onMultipart: onPending == null
          ? null
          : (id) => onPending({'key': objectKey, 'upload_id': id}),
    );
  }

  @override
  Future<void> abortPending(
    DestinationSettings settings,
    Map<String, String> secrets,
    Map<String, String> pending,
  ) => _client(
    settings,
    secrets,
  ).abortMultipartUpload(pending['key']!, pending['upload_id']!);

  @override
  String location(DestinationSettings settings, String? folder, String key) =>
      '${(settings as S3Settings).bucket!.trim()}/${objectKey(folder, key)}';

  @override
  String objectKey(String? folder, String key) =>
      folder == null ? key : '$folder/$key';

  static S3Client _client(
    DestinationSettings settings,
    Map<String, String> secrets,
  ) {
    final s3 = settings as S3Settings;
    return S3Client(
      endpoint: s3.endpointUri,
      region: s3.regionOrDefault,
      bucket: s3.bucket!.trim(),
      accessKeyId: s3.accessKeyId!.trim(),
      secretAccessKey: secrets[S3Settings.secretKey]!,
      pathStyle: s3.pathStyle ?? false,
    );
  }
}
