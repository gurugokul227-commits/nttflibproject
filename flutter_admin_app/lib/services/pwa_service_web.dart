import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

@JS('__bookspherePwa')
external _BookspherePwaBridge? get _bridge;

extension type _BookspherePwaBridge(JSObject _) implements JSObject {
  external bool get isStandalone;
  external bool get canInstall;
  external bool get updateAvailable;
  external bool get isOnline;
  external String get swVersion;
  external JSPromise<JSBoolean> promptInstall();
  external JSPromise<JSBoolean> checkForUpdate();
  external void applyUpdate();
  external set onStateChange(JSFunction? callback);
}

/// Manages Web PWA installation, offline status, and Service Worker updates.
class PwaService extends ChangeNotifier {
  PwaService._internal();
  static final PwaService instance = PwaService._internal();

  static const String _prefInstallDismissed = 'pwa_install_prompt_dismissed_at';

  bool _isStandalone = false;
  bool _canInstall = false;
  bool _updateAvailable = false;
  bool _isOnline = true;
  bool _isCheckingUpdate = false;
  bool _isApplyingUpdate = false;
  bool _installDismissed = false;
  bool _updateDismissedThisSession = false;
  String _swVersion = '';
  bool _initialized = false;

  bool get isWebPwaSupported => true;
  bool get isStandalone => _isStandalone;
  bool get canInstall => _canInstall;
  bool get updateAvailable => _updateAvailable;
  bool get isOnline => _isOnline;
  bool get isCheckingUpdate => _isCheckingUpdate;
  bool get isApplyingUpdate => _isApplyingUpdate;
  bool get installDismissed => _installDismissed;
  bool get updateDismissedThisSession => _updateDismissedThisSession;
  String get swVersion => _swVersion;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final dismissedAt = prefs.getInt(_prefInstallDismissed) ?? 0;
      if (dismissedAt > 0) {
        final ageDays = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(dismissedAt)).inDays;
        // Do not repeatedly re-prompt within 14 days of dismissal
        _installDismissed = ageDays < 14;
      }
    } catch (_) {}

    _syncFromBridge();
    final bridge = _bridge;
    if (bridge != null) {
      bridge.onStateChange = ((JSAny? _) {
        _syncFromBridge();
      }).toJS;
    }
  }

  void _syncFromBridge() {
    final bridge = _bridge;
    if (bridge == null) return;

    final prevUpdate = _updateAvailable;
    _isStandalone = bridge.isStandalone;
    _canInstall = bridge.canInstall;
    _updateAvailable = bridge.updateAvailable;
    _isOnline = bridge.isOnline;
    _swVersion = bridge.swVersion;

    if (!prevUpdate && _updateAvailable) {
      _updateDismissedThisSession = false;
    }
    notifyListeners();
  }

  Future<bool> promptInstall() async {
    final bridge = _bridge;
    if (bridge == null) return false;
    try {
      final accepted = (await bridge.promptInstall().toDart).toDart;
      _syncFromBridge();
      return accepted;
    } catch (_) {
      return false;
    }
  }

  Future<void> dismissInstallPrompt() async {
    _installDismissed = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefInstallDismissed, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  void dismissUpdateBannerForSession() {
    _updateDismissedThisSession = true;
    notifyListeners();
  }

  Future<bool> checkForUpdate() async {
    final bridge = _bridge;
    if (bridge == null) return false;

    _isCheckingUpdate = true;
    notifyListeners();
    try {
      final found = (await bridge.checkForUpdate().toDart).toDart;
      _syncFromBridge();
      if (found) {
        _updateDismissedThisSession = false;
        notifyListeners();
      }
      return found || _updateAvailable;
    } catch (_) {
      return _updateAvailable;
    } finally {
      _isCheckingUpdate = false;
      notifyListeners();
    }
  }

  void applyUpdate() {
    final bridge = _bridge;
    if (bridge == null) return;
    _isApplyingUpdate = true;
    notifyListeners();
    bridge.applyUpdate();
  }
}

