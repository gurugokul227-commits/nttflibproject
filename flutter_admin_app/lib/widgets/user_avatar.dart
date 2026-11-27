import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final String displayName;
  final double radius;
  final bool showBorder;
  final Color? borderColor;
  final double borderWidth;
  final bool isRoundedSquare;
  final double borderRadius;

  const UserAvatar({
    super.key,
    this.photoUrl,
    required this.displayName,
    this.radius = 18,
    this.showBorder = false,
    this.borderColor,
    this.borderWidth = 2.0,
    this.isRoundedSquare = false,
    this.borderRadius = 8.0,
  });

  String _getInitials() {
    final clean = displayName.trim();
    if (clean.isEmpty) return 'A';
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      final first = parts[0][0].toUpperCase();
      final second = parts[1][0].toUpperCase();
      return '$first$second';
    }
    return clean[0].toUpperCase();
  }

  Uint8List? _tryDecodeBase64(String str) {
    try {
      String clean = str.trim();
      if (clean.contains(',')) {
        clean = clean.split(',')[1].trim();
      }
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final diameter = radius * 2;
    final activeBorderColor = borderColor ?? const Color(0xFF2563EB);

    final cleanUrl = photoUrl?.trim();
    final isNetworkUrl = cleanUrl != null &&
        cleanUrl.isNotEmpty &&
        (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://'));
    final isBase64 = cleanUrl != null &&
        cleanUrl.isNotEmpty &&
        (cleanUrl.startsWith('data:image') || cleanUrl.length > 100);

    Widget avatarContent;

    if (isBase64) {
      final bytes = _tryDecodeBase64(cleanUrl);
      if (bytes != null && bytes.isNotEmpty) {
        avatarContent = Image.memory(
          bytes,
          width: diameter,
          height: diameter,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildRoyalBlueInitials(diameter),
        );
      } else {
        avatarContent = _buildRoyalBlueInitials(diameter);
      }
    } else if (isNetworkUrl) {
      avatarContent = Image.network(
        cleanUrl,
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildRoyalBlueInitials(diameter),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _buildRoyalBlueInitials(diameter);
        },
      );
    } else {
      avatarContent = _buildRoyalBlueInitials(diameter);
    }

    final shapeBorder = isRoundedSquare
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            side: showBorder ? BorderSide(color: activeBorderColor, width: borderWidth) : BorderSide.none,
          )
        : null;

    if (isRoundedSquare) {
      return Container(
        width: diameter,
        height: diameter,
        decoration: ShapeDecoration(
          shape: shapeBorder!,
        ),
        clipBehavior: Clip.antiAlias,
        child: avatarContent,
      );
    }

    return Container(
      width: diameter + (showBorder ? borderWidth * 2 : 0),
      height: diameter + (showBorder ? borderWidth * 2 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: showBorder ? Border.all(color: activeBorderColor, width: borderWidth) : null,
      ),
      child: ClipOval(
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: avatarContent,
        ),
      ),
    );
  }

  /// Royal blue gradient circle with white initials (offline fallback guaranteed)
  Widget _buildRoyalBlueInitials(double diameter) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _getInitials(),
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w800,
          fontFamily: 'Inter',
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
