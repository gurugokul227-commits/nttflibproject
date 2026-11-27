import 'package:flutter/foundation.dart';

/// No-op PWA service stub used on Android/native platforms.
class PwaService extends ChangeNotifier {
  PwaService._internal();
  static final PwaService instance = PwaService._internal();

  bool get isWebPwaSupported => false;
  bool get isStandalone => false;
  bool get canInstall => false;
  bool get updateAvailable => false;
  bool get isOnline => true;
  bool get isCheckingUpdate => false;
  bool get isApplyingUpdate => false;
  bool get installDismissed => true;
  bool get updateDismissedThisSession => false;
  String get swVersion => '';

  Future<void> initialize() async {}
  Future<bool> promptInstall() async => false;
  Future<void> dismissInstallPrompt() async {}
  void dismissUpdateBannerForSession() {}
  Future<bool> checkForUpdate() async => false;
  void applyUpdate() {}
}

