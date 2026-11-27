import 'package:flutter/material.dart';

class AppConstants {
  // Application details
  static const String appName = 'NTTF BookSphere Admin';
  static const String appVersion = '1.0.0';

  // Branding Colors
  static const Color royalBlue = Color(0xFF216FE8);
  static const Color accentOrange = Color(0xFFFF8500);
  static const Color bgLight = Color(0xFFF4F7FE);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textMain = Color(0xFF2B3674);
  static const Color textMuted = Color(0xFFA3AED1);
  static const Color textDark = Color(0xFF1B254B);

  // Status Colors
  static const Color statusGreen = Color(0xFF05CD99);
  static const Color statusYellow = Color(0xFFFFB547);
  static const Color statusRed = Color(0xFFEE5D50);
  static const Color statusPurple = Color(0xFF7000FF);
  static const Color statusCyan = Color(0xFF00D3E0);

  // Default Branch
  static const String defaultBranch = 'BTC';

  // Python Backend AI Server default URL
  // 10.0.2.2 is Android emulator localhost; 127.0.0.1 for desktop/web.
  // Can be configured by Admin in Settings
  static const String defaultAiServerUrl = 'http://10.0.2.2:5000';
  static const String fallbackAiServerUrl = 'http://127.0.0.1:5000';
}
