import 'dart:convert';
import 'dart:typed_data';

import 'package:aitutor/core/config/env_config.dart';
import 'package:aitutor/core/services/r2_storage_service.dart';
import 'package:aitutor/shared/models/document_model.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    dotenv.loadFromString(
      envString: '''
CLOUDFLARE_R2_ACCOUNT_ID=6f24e6f5f3ed513e888ba2afe2f726b3
CLOUDFLARE_R2_ACCESS_KEY_ID=f618f56c38482a77c917fae3d47eb30f
CLOUDFLARE_R2_SECRET_ACCESS_KEY=47562fb73c4b79fa0bc8008047b03e1de80239222600b82b27e8adbb7ad28e34
CLOUDFLARE_R2_BUCKET_NAME=aitutior-files
CLOUDFLARE_R2_PUBLIC_URL=https://pub-3eedb1a4ebdb436086b22987e2c392fa.r2.dev
''',
    );
  });

  test('EnvConfig and CloudflareR2Service detect configured R2 credentials', () {
    expect(EnvConfig.r2AccountId, '6f24e6f5f3ed513e888ba2afe2f726b3');
    expect(EnvConfig.r2BucketName, 'aitutior-files');
    expect(
      EnvConfig.r2PublicUrl,
      'https://pub-3eedb1a4ebdb436086b22987e2c392fa.r2.dev',
    );
    expect(CloudflareR2Service.isConfigured, isTrue);
  });

  test('buildPublicUrl and extractObjectKey round-trip cleanly', () {
    final url = CloudflareR2Service.buildPublicUrl('documents/doc-123.txt');
    expect(
      url,
      'https://pub-3eedb1a4ebdb436086b22987e2c392fa.r2.dev/documents/doc-123.txt',
    );
    expect(
      CloudflareR2Service.extractObjectKey(url),
      'documents/doc-123.txt',
    );
    expect(
      CloudflareR2Service.extractObjectKey('/avatars/profile_1.png'),
      'avatars/profile_1.png',
    );
  });

  test('SigV4 signing builds valid R2 endpoint URI and authorization headers', () {
    final signed = CloudflareR2Service.signRequestForTest(
      method: 'PUT',
      objectKey: 'documents/doc-1.txt',
      payloadBytes: Uint8List.fromList(utf8.encode('hello r2')),
      contentType: 'text/plain; charset=utf-8',
      timestamp: DateTime.utc(2026, 11, 25, 8, 0, 0),
    );

    expect(
      signed.uri.toString(),
      'https://6f24e6f5f3ed513e888ba2afe2f726b3.r2.cloudflarestorage.com/aitutior-files/documents/doc-1.txt',
    );
    expect(signed.headers['x-amz-date'], '20261125T080000Z');
    expect(
      signed.headers['Authorization'],
      startsWith(
        'AWS4-HMAC-SHA256 Credential=f618f56c38482a77c917fae3d47eb30f/20261125/auto/s3/aws4_request, SignedHeaders=host;x-amz-content-sha256;x-amz-date, Signature=',
      ),
    );
  });

  test('DocumentModel preserves fileUrl across JSON serialization', () {
    final doc = DocumentModel(
      id: 'd1',
      courseId: 'c1',
      title: 'Lecture 1.pdf',
      fileType: 'pdf',
      pageCount: 12,
      chunkCount: 18,
      createdAt: DateTime.utc(2026, 11, 25),
      fileUrl:
          'https://pub-3eedb1a4ebdb436086b22987e2c392fa.r2.dev/documents/d1/Lecture_1.pdf',
    );

    final roundTrip = DocumentModel.fromJson(doc.toJson());
    expect(roundTrip.fileUrl, doc.fileUrl);
    expect(roundTrip.title, 'Lecture 1.pdf');
  });
}
