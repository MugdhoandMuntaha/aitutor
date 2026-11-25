import 'dart:convert';
import 'dart:typed_data';

import 'package:aitutor/shared/models/user_profile_model.dart';
import 'package:aitutor/shared/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Valid 1x1 transparent PNG bytes.
  final pngBytes = Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ]);

  UserProfileModel buildProfile({String? avatarPath, String preset = 'scholar'}) {
    return UserProfileModel(
      id: 'user-1',
      fullName: 'Test Student',
      email: 'test@example.edu',
      university: 'Test University',
      major: 'CS',
      academicYear: 'Year 3',
      avatarPath: avatarPath,
      avatarPreset: preset,
    );
  }

  testWidgets('ProfileAvatar renders data URI image via Image.memory', (tester) async {
    final dataUri = 'data:image/png;base64,${base64Encode(pngBytes)}';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileAvatar(
            profile: buildProfile(avatarPath: dataUri),
            radius: 32,
          ),
        ),
      ),
    );

    expect(find.byType(ClipOval), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.school), findsNothing);
  });

  testWidgets('ProfileAvatar falls back to preset icon when avatarPath is null or missing file', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileAvatar(
            profile: buildProfile(avatarPath: '/nonexistent/avatar.png', preset: 'code'),
            radius: 24,
          ),
        ),
      ),
    );

    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.byIcon(Icons.code), findsOneWidget);
  });
}
