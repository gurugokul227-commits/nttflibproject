import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/biometric_service.dart';

typedef LockPreferenceReader = Future<AppLockConfig> Function();

/// Immutable snapshot of the active app-lock settings.
class AppLockConfig {
  final String pinCode;
  final bool biometricsEnabled;
  final String lockTimeoutLabel;

  const AppLockConfig({
    required this.pinCode,
    required this.biometricsEnabled,
    required this.lockTimeoutLabel,
  });

  bool get hasPin => pinCode.isNotEmpty;

  bool getLockEnabled({required bool isWeb}) =>
      hasPin || (!isWeb && biometricsEnabled);
}

/// Tracks foreground/background transitions and enforces the configured
/// inactivity lock policy without triggering duplicate lock prompts.
class AppLockController {
  AppLockController({
    BiometricService? biometricService,
    LockPreferenceReader? preferenceReader,
    DateTime Function()? nowProvider,
    this.isWebOverride,
  })  : _biometricService = biometricService ?? BiometricService.instance,
        _preferenceReader = preferenceReader ?? _defaultPreferenceReader,
        _now = nowProvider ?? DateTime.now;

  static final AppLockController instance = AppLockController();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final BiometricService _biometricService;
  final LockPreferenceReader _preferenceReader;
  final DateTime Function() _now;
  final bool? isWebOverride;

  bool _isLockVisible = false;
  bool _isUserSessionActive = false;
  bool _pausedDuringBiometricPrompt = false;
  DateTime? _backgroundedAt;

  bool get isLockVisible => _isLockVisible;
  bool get isUserSessionActive => _isUserSessionActive;
  bool get _isWeb => isWebOverride ?? kIsWeb;

  static Future<AppLockConfig> _defaultPreferenceReader() async {
    final prefs = await SharedPreferences.getInstance();
    return AppLockConfig(
      pinCode: prefs.getString('admin_pin_code') ?? '',
      biometricsEnabled: prefs.getBool('admin_biometrics_enabled') ?? false,
      lockTimeoutLabel: prefs.getString('admin_lock_timeout') ?? '5 min',
    );
  }

  /// Parses Settings timeout labels into durations.
  /// Returns `null` when locking on background is disabled (`'Never'`).
  static Duration? parseTimeout(String label) {
    final normalized = label.trim().toLowerCase();
    if (normalized == 'never' || normalized == 'off') {
      return null;
    }
    if (normalized == 'immediate' || normalized == 'immediately') {
      return Duration.zero;
    }
    if (normalized.startsWith('1 ')) {
      return const Duration(minutes: 1);
    }
    if (normalized.startsWith('5 ')) {
      return const Duration(minutes: 5);
    }
    if (normalized.startsWith('15 ')) {
      return const Duration(minutes: 15);
    }
    return const Duration(minutes: 5);
  }

  void setUserSessionActive(bool active) {
    _isUserSessionActive = active;
    if (!active) {
      _backgroundedAt = null;
      _pausedDuringBiometricPrompt = false;
      _isLockVisible = false;
    }
  }

  void markLockScreenShown() {
    _isLockVisible = true;
    _backgroundedAt = null;
  }

  void markUnlocked() {
    _isLockVisible = false;
    _backgroundedAt = null;
    _pausedDuringBiometricPrompt = false;
  }

  /// Called when the app enters background (`paused` / `hidden`).
  void onAppPaused() {
    if (!_isUserSessionActive || _isLockVisible) return;
    if (_biometricService.isAuthFlowActive) {
      _pausedDuringBiometricPrompt = true;
      return;
    }
    _pausedDuringBiometricPrompt = false;
    _backgroundedAt ??= _now();
  }

  /// Evaluates whether the app should lock when returning to the foreground.
  Future<bool> shouldLockOnResume() async {
    if (!_isUserSessionActive || _isLockVisible) {
      return false;
    }

    if (_pausedDuringBiometricPrompt || _biometricService.isAuthFlowActive) {
      _pausedDuringBiometricPrompt = false;
      _backgroundedAt = null;
      return false;
    }

    final backgroundedAt = _backgroundedAt;
    _backgroundedAt = null;
    if (backgroundedAt == null) {
      return false;
    }

    final config = await _preferenceReader();
    if (!config.getLockEnabled(isWeb: _isWeb)) {
      return false;
    }

    final timeout = parseTimeout(config.lockTimeoutLabel);
    if (timeout == null) {
      return false;
    }

    final elapsed = _now().difference(backgroundedAt);
    return elapsed >= timeout;
  }

  /// Pushes the lock route using [routeBuilder] when resume locking is needed.
  Future<void> handleAppResumed({
    required WidgetBuilder lockScreenBuilder,
  }) async {
    final lockRequired = await shouldLockOnResume();
    if (!lockRequired) return;

    final nav = navigatorKey.currentState;
    if (nav == null || _isLockVisible) return;

    markLockScreenShown();
    try {
      await nav.push<void>(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          settings: const RouteSettings(name: '/resume-lock'),
          builder: lockScreenBuilder,
        ),
      );
    } finally {
      _isLockVisible = false;
    }
  }
}
