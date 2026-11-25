import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../models/user_profile_model.dart';

/// Displays the user's custom avatar (data URI, network/blob URL, or native file)
/// and falls back cleanly to the selected academic preset icon on missing or invalid images.
class ProfileAvatar extends StatelessWidget {
  final UserProfileModel profile;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.profile,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final diameter = radius * 2;
    final avatarPath = profile.avatarPath;

    Widget? imageWidget;
    if (avatarPath != null && avatarPath.isNotEmpty) {
      if (avatarPath.startsWith('data:image/')) {
        final bytes = _decodeDataUri(avatarPath);
        if (bytes != null) {
          imageWidget = Image.memory(
            bytes,
            width: diameter,
            height: diameter,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _buildPresetFallback(context),
          );
        }
      } else if (avatarPath.startsWith('http://') ||
          avatarPath.startsWith('https://') ||
          avatarPath.startsWith('blob:')) {
        imageWidget = Image.network(
          avatarPath,
          width: diameter,
          height: diameter,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildPresetFallback(context),
        );
      } else if (!kIsWeb) {
        final file = File(avatarPath);
        if (file.existsSync()) {
          imageWidget = Image.file(
            file,
            width: diameter,
            height: diameter,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildPresetFallback(context),
          );
        }
      }
    }

    if (imageWidget != null) {
      return ClipOval(
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: imageWidget,
        ),
      );
    }

    return _buildPresetFallback(context);
  }

  Uint8List? _decodeDataUri(String dataUri) {
    try {
      return UriData.parse(dataUri).contentAsBytes();
    } catch (_) {
      final commaIndex = dataUri.indexOf(',');
      if (commaIndex == -1 || commaIndex + 1 >= dataUri.length) return null;
      try {
        return base64Decode(dataUri.substring(commaIndex + 1));
      } catch (_) {
        return null;
      }
    }
  }

  Widget _buildPresetFallback(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;

    return CircleAvatar(
      radius: radius,
      backgroundColor: accent.withValues(alpha: 0.12),
      child: Icon(
        _presetIcon(profile.avatarPreset),
        color: accent,
        size: radius * 1.1,
      ),
    );
  }

  IconData _presetIcon(String preset) {
    switch (preset) {
      case 'student_male':
        return Icons.face;
      case 'student_female':
        return Icons.face_3;
      case 'scholar':
        return Icons.school;
      case 'graduate':
        return Icons.military_tech;
      case 'code':
        return Icons.code;
      case 'book':
        return Icons.menu_book;
      default:
        return Icons.school;
    }
  }
}
