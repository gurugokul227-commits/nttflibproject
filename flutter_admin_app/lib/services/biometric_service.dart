import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';

/// Describes the biometric hardware and enrollment state of the current device.
enum BiometricAvailability {
  available,
  notEnrolled,
  noHardware,
  unsupportedPlatform,
}

/// Snapshot of device biometric and device-credential capabilities.
class BiometricCapabilities {
  final bool isWeb;
  final bool canCheckBiometrics;
  final bool isDeviceSupported;
  final List<BiometricType> availableBiometrics;

  const BiometricCapabilities({
    required this.isWeb,
    required this.canCheckBiometrics,
    required this.isDeviceSupported,
    required this.availableBiometrics,
  });

  /// True when at least one biometric factor is enrolled on the device.
  ///
  /// Note: `local_auth_android` reports `BiometricType.weak` and
  /// `BiometricType.strong` rather than `BiometricType.fingerprint`.
  bool get hasEnrolledBiometrics => availableBiometrics.isNotEmpty;

  /// True when fingerprint-capable hardware (or Android strong/weak biometric
  /// class) is enrolled.
  bool get hasFingerprintOrBiometricEnrolled => availableBiometrics.any(
        (type) =>
            type == BiometricType.fingerprint ||
            type == BiometricType.strong ||
            type == BiometricType.weak ||
            type == BiometricType.face ||
            type == BiometricType.iris,
      );

  /// High-level availability classification for UI decisions.
  BiometricAvailability get availability {
    if (isWeb) return BiometricAvailability.unsupportedPlatform;
    if (hasEnrolledBiometrics) return BiometricAvailability.available;
    if (canCheckBiometrics) return BiometricAvailability.notEnrolled;
    return BiometricAvailability.noHardware;
  }

  /// True when an enrolled biometric can be used right now.
  bool get isReadyForBiometricAuth =>
      !isWeb && canCheckBiometrics && hasEnrolledBiometrics;

  /// True when OS-level PIN / pattern / password fallback is supported.
  bool get hasDeviceCredentialFallback => !isWeb && isDeviceSupported;
}

/// Detailed outcome of a biometric / device-credential prompt.
enum BiometricAuthStatus {
  success,
  cancelledOrFailed,
  notAvailable,
  notEnrolled,
  passcodeNotSet,
  lockedOut,
  permanentlyLockedOut,
  inProgress,
  unsupportedPlatform,
  error,
}

/// Result returned by [BiometricService] after an authentication attempt.
class BiometricAuthResult {
  final BiometricAuthStatus status;
  final String message;
  final String? errorCode;

  const BiometricAuthResult({
    required this.status,
    required this.message,
    this.errorCode,
  });

  bool get isSuccess => status == BiometricAuthStatus.success;

  bool get isLockout =>
      status == BiometricAuthStatus.lockedOut ||
      status == BiometricAuthStatus.permanentlyLockedOut;
}

/// Production-safe wrapper around `local_auth` with explicit error mapping,
/// capability inspection, and lifecycle-guard flags so system BiometricPrompt
/// focus transitions never cause duplicate lock prompts.
class BiometricService {
  BiometricService({
    LocalAuthentication? localAuth,
    this.isWebOverride,
    DateTime Function()? nowProvider,
    this.authResumeGracePeriod = const Duration(milliseconds: 1200),
  })  : _localAuth = localAuth ?? LocalAuthentication(),
        _now = nowProvider ?? DateTime.now;

  static final BiometricService instance = BiometricService();

  final LocalAuthentication _localAuth;
  final bool? isWebOverride;
  final DateTime Function() _now;
  final Duration authResumeGracePeriod;

  bool _isAuthenticating = false;
  DateTime? _lastAuthCompletedAt;

  bool get _isWeb => isWebOverride ?? kIsWeb;

  /// True while a native biometric prompt is open or just closed within the
  /// grace window so app lifecycle observers ignore the OS overlay transition.
  bool get isAuthFlowActive {
    if (_isAuthenticating) return true;
    final completedAt = _lastAuthCompletedAt;
    if (completedAt == null) return false;
    return _now().difference(completedAt) < authResumeGracePeriod;
  }

  /// Queries biometric hardware support, OS device-credential support, and
  /// currently enrolled biometric modalities without throwing on platform quirks.
  Future<BiometricCapabilities> checkCapabilities() async {
    if (_isWeb) {
      return const BiometricCapabilities(
        isWeb: true,
        canCheckBiometrics: false,
        isDeviceSupported: false,
        availableBiometrics: <BiometricType>[],
      );
    }

    bool canCheckBiometrics = false;
    bool isDeviceSupported = false;
    List<BiometricType> availableBiometrics = const <BiometricType>[];

    try {
      canCheckBiometrics = await _localAuth.canCheckBiometrics;
    } catch (_) {
      canCheckBiometrics = false;
    }

    try {
      isDeviceSupported = await _localAuth.isDeviceSupported();
    } catch (_) {
      isDeviceSupported = false;
    }

    try {
      availableBiometrics = await _localAuth.getAvailableBiometrics();
    } catch (_) {
      availableBiometrics = const <BiometricType>[];
    }

    return BiometricCapabilities(
      isWeb: false,
      canCheckBiometrics: canCheckBiometrics || availableBiometrics.isNotEmpty,
      isDeviceSupported: isDeviceSupported,
      availableBiometrics: availableBiometrics,
    );
  }

  /// Used in Settings before enabling Fingerprint Lock so we confirm the device
  /// has an enrolled biometric sensor and that the real user approves it.
  Future<BiometricAuthResult> verifyForEnrollment({
    String localizedReason =
        'Scan your fingerprint to enable biometric lock for NTTF BookSphere',
  }) async {
    final caps = await checkCapabilities();
    if (caps.isWeb) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.unsupportedPlatform,
        message: 'Biometric lock is available on Android devices only.',
      );
    }
    if (caps.availability == BiometricAvailability.noHardware) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.notAvailable,
        message: 'This device does not have biometric/fingerprint hardware.',
      );
    }
    if (!caps.hasEnrolledBiometrics) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.notEnrolled,
        message:
            'No fingerprint or biometric is enrolled. Please add one in Android Settings > Security.',
      );
    }

    return _runAuth(
      localizedReason: localizedReason,
      biometricOnly: true,
    );
  }

  /// Prompts the user to unlock the application using native Android
  /// BiometricPrompt. When [allowDeviceCredential] is true (default), Android
  /// prompts fingerprint/biometrics first and allows OS PIN/Pattern/Password
  /// fallback if the user chooses or if biometrics hit lockout.
  Future<BiometricAuthResult> authenticateForUnlock({
    String localizedReason = 'Verify your identity to unlock NTTF BookSphere',
    bool allowDeviceCredential = true,
  }) async {
    final caps = await checkCapabilities();
    if (caps.isWeb) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.unsupportedPlatform,
        message: 'Biometric authentication is not supported on Web.',
      );
    }

    if (!caps.hasEnrolledBiometrics &&
        (!allowDeviceCredential || !caps.hasDeviceCredentialFallback)) {
      final status = caps.availability == BiometricAvailability.notEnrolled
          ? BiometricAuthStatus.notEnrolled
          : BiometricAuthStatus.notAvailable;
      final message = status == BiometricAuthStatus.notEnrolled
          ? 'No biometrics are enrolled on this device. Register a fingerprint in device Settings or use your App PIN.'
          : 'Biometric hardware is unavailable on this device.';
      return BiometricAuthResult(status: status, message: message);
    }

    return _runAuth(
      localizedReason: localizedReason,
      biometricOnly: !allowDeviceCredential,
    );
  }

  /// Attempts OS stopAuthentication safely.
  Future<void> cancelOngoingAuthentication() async {
    if (_isWeb) return;
    try {
      await _localAuth.stopAuthentication();
    } catch (_) {
      // Ignore stop failures when no prompt is active.
    } finally {
      _isAuthenticating = false;
      _lastAuthCompletedAt = _now();
    }
  }

  Future<BiometricAuthResult> _runAuth({
    required String localizedReason,
    required bool biometricOnly,
  }) async {
    if (_isAuthenticating) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.inProgress,
        message: 'Authentication prompt is already active.',
        errorCode: 'auth_in_progress',
      );
    }

    _isAuthenticating = true;
    try {
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          useErrorDialogs: false,
          stickyAuth: true,
          sensitiveTransaction: true,
          biometricOnly: biometricOnly,
        ),
      );

      if (didAuthenticate) {
        return const BiometricAuthResult(
          status: BiometricAuthStatus.success,
          message: 'Authenticated successfully.',
        );
      }

      return const BiometricAuthResult(
        status: BiometricAuthStatus.cancelledOrFailed,
        message: 'Authentication was cancelled or did not match. Tap Retry to try again.',
      );
    } on PlatformException catch (e) {
      return _mapPlatformException(e);
    } catch (e) {
      return BiometricAuthResult(
        status: BiometricAuthStatus.error,
        message: 'Authentication failed unexpectedly: $e',
      );
    } finally {
      _isAuthenticating = false;
      _lastAuthCompletedAt = _now();
    }
  }

  BiometricAuthResult _mapPlatformException(PlatformException e) {
    switch (e.code) {
      case auth_error.notEnrolled:
        return BiometricAuthResult(
          status: BiometricAuthStatus.notEnrolled,
          message:
              'No fingerprint is enrolled on this phone. Please enroll one in device Settings.',
          errorCode: e.code,
        );
      case auth_error.notAvailable:
        return BiometricAuthResult(
          status: BiometricAuthStatus.notAvailable,
          message: 'Fingerprint sensor is unavailable on this device.',
          errorCode: e.code,
        );
      case auth_error.passcodeNotSet:
        return BiometricAuthResult(
          status: BiometricAuthStatus.passcodeNotSet,
          message:
              'Device screen lock (PIN/pattern/password) must be set in Android Settings before using biometrics.',
          errorCode: e.code,
        );
      case auth_error.lockedOut:
        return BiometricAuthResult(
          status: BiometricAuthStatus.lockedOut,
          message:
              'Too many failed biometric attempts. Wait 30 seconds or unlock with Device PIN/App PIN.',
          errorCode: e.code,
        );
      case auth_error.permanentlyLockedOut:
        return BiometricAuthResult(
          status: BiometricAuthStatus.permanentlyLockedOut,
          message:
              'Biometrics temporarily locked by Android security policy. Use Device PIN/Password or App PIN to unlock.',
          errorCode: e.code,
        );
      case auth_error.otherOperatingSystem:
      case auth_error.biometricOnlyNotSupported:
        return BiometricAuthResult(
          status: BiometricAuthStatus.unsupportedPlatform,
          message: 'This authentication mode is not supported on this device.',
          errorCode: e.code,
        );
      case 'auth_in_progress':
        return BiometricAuthResult(
          status: BiometricAuthStatus.inProgress,
          message: 'Authentication is already in progress.',
          errorCode: e.code,
        );
      default:
        return BiometricAuthResult(
          status: BiometricAuthStatus.error,
          message: e.message?.isNotEmpty == true
              ? e.message!
              : 'Biometric authentication could not complete (${e.code}).',
          errorCode: e.code,
        );
    }
  }
}
