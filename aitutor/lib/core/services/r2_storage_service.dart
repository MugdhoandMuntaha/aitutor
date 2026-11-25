import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/env_config.dart';

class CloudflareR2Service {
  static String get accountId => EnvConfig.r2AccountId;
  static String get accessKeyId => EnvConfig.r2AccessKeyId;
  static String get secretAccessKey => EnvConfig.r2SecretAccessKey;
  static String get bucketName => EnvConfig.r2BucketName;
  static String get publicUrlBase => EnvConfig.r2PublicUrl;

  static bool get isConfigured =>
      accountId.isNotEmpty &&
      !accountId.startsWith('your_') &&
      accessKeyId.isNotEmpty &&
      !accessKeyId.startsWith('your_') &&
      secretAccessKey.isNotEmpty &&
      !secretAccessKey.startsWith('your_') &&
      bucketName.isNotEmpty;

  /// Normalizes an object key or extracts it from a full R2 public/S3 URL.
  static String? extractObjectKey(String pathOrUrl) {
    final trimmed = pathOrUrl.trim();
    if (trimmed.isEmpty) return null;

    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final base = publicUrlBase.endsWith('/')
        ? publicUrlBase.substring(0, publicUrlBase.length - 1)
        : publicUrlBase;
    if (base.isNotEmpty && trimmed.startsWith('$base/')) {
      return trimmed.substring(base.length + 1);
    }

    final segments = uri.pathSegments;
    if (segments.isEmpty) return null;
    if (segments.first == bucketName && segments.length > 1) {
      return segments.sublist(1).join('/');
    }
    return segments.join('/');
  }

  /// Builds the public URL for an object key in the configured R2 bucket.
  static String buildPublicUrl(String key) {
    final cleanKey = key.startsWith('/') ? key.substring(1) : key;
    if (publicUrlBase.isNotEmpty) {
      final base = publicUrlBase.endsWith('/')
          ? publicUrlBase.substring(0, publicUrlBase.length - 1)
          : publicUrlBase;
      return '$base/$cleanKey';
    }
    return 'https://pub-$accountId.r2.dev/$cleanKey';
  }

  /// Uploads a local file to Cloudflare R2 bucket and returns its public URL.
  static Future<String?> uploadFile({
    required String remotePath,
    required File file,
    String contentType = 'application/octet-stream',
  }) async {
    if (kIsWeb) return null;
    if (!await file.exists()) {
      debugPrint("❌ CloudflareR2: File does not exist at ${file.path}");
      return null;
    }
    final bytes = await file.readAsBytes();
    return uploadBytes(
      remotePath: remotePath,
      bytes: bytes,
      contentType: contentType,
    );
  }

  /// Uploads raw bytes to Cloudflare R2 bucket and returns its public URL.
  static Future<String?> uploadBytes({
    required String remotePath,
    required Uint8List bytes,
    String contentType = 'application/octet-stream',
  }) async {
    if (!isConfigured) {
      debugPrint("⚠️ CloudflareR2: Credentials not fully configured in .env");
      return null;
    }

    try {
      final key = _sanitizeKey(remotePath);
      final signed = _signRequest(
        method: 'PUT',
        objectKey: key,
        payloadBytes: bytes,
        contentType: contentType,
      );

      final response = await http.put(
        signed.uri,
        headers: signed.headers,
        body: bytes,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final finalPublicUrl = buildPublicUrl(key);
        debugPrint("✅ CloudflareR2: Uploaded $key -> $finalPublicUrl");
        return finalPublicUrl;
      } else {
        debugPrint(
            "❌ CloudflareR2 upload failed (${response.statusCode}): ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("❌ CloudflareR2 upload error: $e");
      return null;
    }
  }

  /// Downloads raw bytes from an R2 public URL or signed S3 endpoint fallback.
  static Future<Uint8List?> fetchBytes(String pathOrUrl) async {
    final trimmed = pathOrUrl.trim();
    if (trimmed.isEmpty) return null;

    try {
      // 1. Try direct public URL fetch first when given an HTTP(S) URL.
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        final resp = await http.get(Uri.parse(trimmed));
        if (resp.statusCode == 200) {
          return resp.bodyBytes;
        }
      }

      // 2. Fall back to SigV4-signed GET against R2 S3 endpoint.
      if (!isConfigured) return null;
      final key = extractObjectKey(trimmed);
      if (key == null || key.isEmpty) return null;

      final signed = _signRequest(
        method: 'GET',
        objectKey: _sanitizeKey(key),
        payloadBytes: Uint8List(0),
      );
      final resp = await http.get(signed.uri, headers: signed.headers);
      if (resp.statusCode == 200) {
        return resp.bodyBytes;
      }
    } catch (e) {
      debugPrint("⚠️ CloudflareR2 fetchBytes error: $e");
    }
    return null;
  }

  /// Downloads UTF-8 text content from an R2 public URL or signed S3 endpoint.
  static Future<String?> fetchTextContent(String pathOrUrl) async {
    final bytes = await fetchBytes(pathOrUrl);
    if (bytes == null) return null;
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// Deletes an object from Cloudflare R2 by key or public URL.
  static Future<bool> deleteObject(String pathOrUrl) async {
    if (!isConfigured) return false;
    final key = extractObjectKey(pathOrUrl);
    if (key == null || key.isEmpty) return false;

    try {
      final signed = _signRequest(
        method: 'DELETE',
        objectKey: _sanitizeKey(key),
        payloadBytes: Uint8List(0),
      );
      final response = await http.delete(signed.uri, headers: signed.headers);
      if (response.statusCode == 200 || response.statusCode == 204) {
        debugPrint("✅ CloudflareR2: Deleted $key");
        return true;
      }
      debugPrint(
          "⚠️ CloudflareR2 delete failed (${response.statusCode}): ${response.body}");
    } catch (e) {
      debugPrint("❌ CloudflareR2 delete error: $e");
    }
    return false;
  }

  static String _sanitizeKey(String rawKey) {
    final trimmed = rawKey.startsWith('/') ? rawKey.substring(1) : rawKey;
    return trimmed
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .map((segment) => segment.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_'))
        .join('/');
  }

  @visibleForTesting
  static ({Uri uri, Map<String, String> headers}) signRequestForTest({
    required String method,
    required String objectKey,
    required Uint8List payloadBytes,
    String? contentType,
    DateTime? timestamp,
  }) =>
      _signRequest(
        method: method,
        objectKey: objectKey,
        payloadBytes: payloadBytes,
        contentType: contentType,
        timestamp: timestamp,
      );

  static ({Uri uri, Map<String, String> headers}) _signRequest({
    required String method,
    required String objectKey,
    required Uint8List payloadBytes,
    String? contentType,
    DateTime? timestamp,
  }) {
    final host = '$accountId.r2.cloudflarestorage.com';
    final encodedPath =
        '/$bucketName/${objectKey.split('/').map(Uri.encodeComponent).join('/')}';
    final uri = Uri.parse('https://$host$encodedPath');

    final now = (timestamp ?? DateTime.now()).toUtc();
    final amzDate = _formatAmzDate(now);
    final dateStamp = _formatDateStamp(now);
    final payloadHash = sha256.convert(payloadBytes).toString();

    final canonicalHeaders =
        'host:$host\nx-amz-content-sha256:$payloadHash\nx-amz-date:$amzDate\n';
    const signedHeaders = 'host;x-amz-content-sha256;x-amz-date';

    final canonicalRequest = [
      method,
      encodedPath,
      '',
      canonicalHeaders,
      signedHeaders,
      payloadHash,
    ].join('\n');

    const region = 'auto';
    const service = 's3';
    final credentialScope = '$dateStamp/$region/$service/aws4_request';

    final stringToSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      credentialScope,
      sha256.convert(utf8.encode(canonicalRequest)).toString(),
    ].join('\n');

    final signingKey =
        _getSignatureKey(secretAccessKey, dateStamp, region, service);
    final signature = _hmacHex(signingKey, stringToSign);

    final authorizationHeader =
        'AWS4-HMAC-SHA256 Credential=$accessKeyId/$credentialScope, SignedHeaders=$signedHeaders, Signature=$signature';

    // Browser XHR/Fetch forbids setting the Host header manually on web.
    final headers = <String, String>{
      if (!kIsWeb) 'Host': host,
      if (contentType != null && contentType.isNotEmpty)
        'Content-Type': contentType,
      'x-amz-date': amzDate,
      'x-amz-content-sha256': payloadHash,
      'Authorization': authorizationHeader,
    };

    return (uri: uri, headers: headers);
  }

  static Uint8List _getSignatureKey(
      String key, String dateStamp, String regionName, String serviceName) {
    final kSecret = utf8.encode('AWS4$key');
    final kDate = _hmac(kSecret, dateStamp);
    final kRegion = _hmac(kDate, regionName);
    final kService = _hmac(kRegion, serviceName);
    final kSigning = _hmac(kService, 'aws4_request');
    return Uint8List.fromList(kSigning);
  }

  static List<int> _hmac(List<int> key, String data) {
    final hmac = Hmac(sha256, key);
    return hmac.convert(utf8.encode(data)).bytes;
  }

  static String _hmacHex(List<int> key, String data) {
    final hmac = Hmac(sha256, key);
    return hmac.convert(utf8.encode(data)).toString();
  }

  static String _formatAmzDate(DateTime dt) {
    return dt.toIso8601String().replaceAll(RegExp(r'[:-]|\.\d+'), '');
  }

  static String _formatDateStamp(DateTime dt) {
    return _formatAmzDate(dt).substring(0, 8);
  }
}
