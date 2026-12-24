// ignore_for_file: subtype_of_sealed_class

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_admin_app/models/admin_user.dart';
import 'package:flutter_admin_app/models/notification_item.dart';
import 'package:flutter_admin_app/providers/ai_assistant_provider.dart';
import 'package:flutter_admin_app/providers/auth_provider.dart';
import 'package:flutter_admin_app/providers/dashboard_provider.dart';
import 'package:flutter_admin_app/providers/language_provider.dart';
import 'package:flutter_admin_app/providers/theme_provider.dart';
import 'package:flutter_admin_app/screens/app_lock_screen.dart';
import 'package:flutter_admin_app/screens/settings_screen.dart';
import 'package:flutter_admin_app/services/app_lock_controller.dart';
import 'package:flutter_admin_app/services/biometric_service.dart';
import 'package:flutter_admin_app/theme/app_theme.dart';

class _FakeLocalAuth implements LocalAuthentication {
  bool canCheckResult = true;
  bool isSupportedResult = true;
  List<BiometricType> availableResult = <BiometricType>[BiometricType.strong];
  bool authenticateResult = true;
  PlatformException? authenticateException;
  PlatformException? capabilityException;

  int authenticateCalls = 0;
  AuthenticationOptions? lastOptions;
  String? lastReason;

  @override
  Future<bool> get canCheckBiometrics async {
    if (capabilityException != null) throw capabilityException!;
    return canCheckResult;
  }

  @override
  Future<bool> isDeviceSupported() async {
    if (capabilityException != null) throw capabilityException!;
    return isSupportedResult;
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    if (capabilityException != null) throw capabilityException!;
    return availableResult;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const [],
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    authenticateCalls++;
    lastReason = localizedReason;
    lastOptions = options;
    if (authenticateException != null) throw authenticateException!;
    return authenticateResult;
  }

  @override
  Future<bool> stopAuthentication() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubAuthProvider extends ChangeNotifier implements AuthProvider {
  bool signedOut = false;

  @override
  AdminUser? get currentAdmin => AdminUser(
        uid: '',
        displayName: 'Test Admin',
        email: 'admin@nttf.co.in',
        branch: 'BTC',
      );

  @override
  bool get isAuthenticated => true;

  @override
  Future<void> signOut() async {
    signedOut = true;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubLanguageProvider extends ChangeNotifier implements LanguageProvider {
  @override
  String get currentLanguage => 'en';

  @override
  String t(String key, [String? fallback]) => fallback ?? key;

  @override
  Future<void> setLanguage(String langCode) async {}

  @override
  void setAdminUid(String? uid) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubAiProvider extends ChangeNotifier implements AiAssistantProvider {
  @override
  bool get isOnline => false;

  @override
  void setLanguage(String lang) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubDashboardProvider extends ChangeNotifier implements DashboardProvider {
  @override
  int get unreadNotificationsCount => 0;

  @override
  List<NotificationItem> get recentActivities => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AppLockController.instance.setUserSessionActive(false);
    AppLockController.instance.markUnlocked();
  });

  group('BiometricService capability and authentication states', () {
    test('detects fingerprint available and enrolled on Android strong/weak types', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.weak, BiometricType.strong];

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      final caps = await service.checkCapabilities();
      expect(caps.availability, BiometricAvailability.available);
      expect(caps.hasEnrolledBiometrics, isTrue);
      expect(caps.hasFingerprintOrBiometricEnrolled, isTrue);
      expect(caps.isReadyForBiometricAuth, isTrue);
      expect(caps.hasDeviceCredentialFallback, isTrue);
    });

    test('detects fingerprint hardware available but not enrolled', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = const [];

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      final caps = await service.checkCapabilities();
      expect(caps.availability, BiometricAvailability.notEnrolled);
      expect(caps.hasEnrolledBiometrics, isFalse);

      final enrollResult = await service.verifyForEnrollment();
      expect(enrollResult.isSuccess, isFalse);
      expect(enrollResult.status, BiometricAuthStatus.notEnrolled);
      expect(fakeAuth.authenticateCalls, 0);
    });

    test('handles device with no fingerprint hardware cleanly without crashing', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = false
        ..isSupportedResult = false
        ..availableResult = const [];

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      final caps = await service.checkCapabilities();
      expect(caps.availability, BiometricAvailability.noHardware);
      expect(caps.hasEnrolledBiometrics, isFalse);

      final enrollResult = await service.verifyForEnrollment();
      expect(enrollResult.isSuccess, isFalse);
      expect(enrollResult.status, BiometricAuthStatus.notAvailable);

      final unlockResult = await service.authenticateForUnlock();
      expect(unlockResult.isSuccess, isFalse);
      expect(unlockResult.status, BiometricAuthStatus.notAvailable);
    });

    test('authenticates successfully when native fingerprint matches', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.strong]
        ..authenticateResult = true;

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      final result = await service.authenticateForUnlock();
      expect(result.isSuccess, isTrue);
      expect(result.status, BiometricAuthStatus.success);
      expect(fakeAuth.authenticateCalls, 1);
      expect(fakeAuth.lastOptions?.useErrorDialogs, isFalse);
      expect(fakeAuth.lastOptions?.stickyAuth, isTrue);
      expect(fakeAuth.lastOptions?.biometricOnly, isFalse);
    });

    test('returns cancelledOrFailed when user cancels or fingerprint fails', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.strong]
        ..authenticateResult = false;

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      final result = await service.authenticateForUnlock();
      expect(result.isSuccess, isFalse);
      expect(result.status, BiometricAuthStatus.cancelledOrFailed);
    });

    test('maps temporary and permanent biometric lockouts cleanly', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.strong];

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      fakeAuth.authenticateException = PlatformException(code: auth_error.lockedOut);
      final tempLock = await service.authenticateForUnlock();
      expect(tempLock.isSuccess, isFalse);
      expect(tempLock.isLockout, isTrue);
      expect(tempLock.status, BiometricAuthStatus.lockedOut);

      fakeAuth.authenticateException = PlatformException(code: auth_error.permanentlyLockedOut);
      final permLock = await service.authenticateForUnlock();
      expect(permLock.isSuccess, isFalse);
      expect(permLock.isLockout, isTrue);
      expect(permLock.status, BiometricAuthStatus.permanentlyLockedOut);
    });

    test('verifyForEnrollment uses biometricOnly: true to enforce real sensor scan', () async {
      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.weak]
        ..authenticateResult = true;

      final service = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
      );

      final res = await service.verifyForEnrollment();
      expect(res.isSuccess, isTrue);
      expect(fakeAuth.lastOptions?.biometricOnly, isTrue);
    });
  });

  group('AppLockController background and resume lifecycle', () {
    test('locks according to configured timeout and skips during active biometric prompt', () async {
      DateTime now = DateTime(2026, 12, 24, 10, 0, 0);
      final fakeAuth = _FakeLocalAuth()..authenticateResult = true;
      final bioService = BiometricService(
        localAuth: fakeAuth,
        isWebOverride: false,
        nowProvider: () => now,
        authResumeGracePeriod: const Duration(seconds: 2),
      );

      String timeoutLabel = '5 min';
      final controller = AppLockController(
        biometricService: bioService,
        nowProvider: () => now,
        isWebOverride: false,
        preferenceReader: () async => AppLockConfig(
          pinCode: '',
          biometricsEnabled: true,
          lockTimeoutLabel: timeoutLabel,
        ),
      );

      controller.setUserSessionActive(true);

      // Before timeout (2 minutes < 5 min) -> does not lock
      controller.onAppPaused();
      now = now.add(const Duration(minutes: 2));
      expect(await controller.shouldLockOnResume(), isFalse);

      // After timeout elapsed (6 minutes >= 5 min) -> locks
      controller.onAppPaused();
      now = now.add(const Duration(minutes: 6));
      expect(await controller.shouldLockOnResume(), isTrue);

      // Immediate timeout -> locks immediately on resume
      timeoutLabel = 'Immediate';
      controller.onAppPaused();
      expect(await controller.shouldLockOnResume(), isTrue);

      // Never timeout -> does not lock even after hours
      timeoutLabel = 'Never';
      controller.onAppPaused();
      now = now.add(const Duration(hours: 3));
      expect(await controller.shouldLockOnResume(), isFalse);

      // Grace window right after biometric prompt -> does not double-lock
      timeoutLabel = 'Immediate';
      await bioService.authenticateForUnlock();
      controller.onAppPaused();
      now = now.add(const Duration(milliseconds: 500));
      expect(await controller.shouldLockOnResume(), isFalse);
    });
  });

  group('AppLockScreen & SettingsScreen widget behavior', () {
    testWidgets('AppLockScreen unlocks on biometric match and supports retry when cancelled without trapping on empty PIN', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'admin_biometrics_enabled': true,
        'admin_pin_code': '',
        'admin_name': 'Guru',
      });

      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.strong]
        ..authenticateResult = false; // First prompt cancelled

      final bioService = BiometricService(localAuth: fakeAuth, isWebOverride: false);
      bool unlocked = false;

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _StubAuthProvider(),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: AppLockScreen(
              biometricService: bioService,
              isWebOverride: false,
              onUnlocked: () => unlocked = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should remain locked, NOT show 6-digit PIN keypad (no PIN configured), and offer Retry
      expect(unlocked, isFalse);
      expect(find.text('Enter your 6-digit security PIN'), findsNothing);
      expect(find.text('Retry Biometric Unlock'), findsOneWidget);

      // Next attempt succeeds
      fakeAuth.authenticateResult = true;
      await tester.tap(find.text('Retry Biometric Unlock'));
      await tester.pumpAndSettle();

      expect(unlocked, isTrue);
    });

    testWidgets('AppLockScreen allows 6-digit PIN unlock when configured and rejects wrong PIN', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'admin_biometrics_enabled': false,
        'admin_pin_code': '123456',
        'admin_name': 'Guru',
      });

      bool unlocked = false;

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _StubAuthProvider(),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: AppLockScreen(
              isWebOverride: false,
              onUnlocked: () => unlocked = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Enter your 6-digit security PIN'), findsOneWidget);

      // Enter wrong PIN 111111
      for (int i = 0; i < 6; i++) {
        await tester.tap(find.text('1'));
      }
      await tester.pumpAndSettle();

      expect(unlocked, isFalse);
      expect(find.text('Incorrect PIN. Please try again.'), findsOneWidget);

      // Enter right PIN 123456
      for (final d in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(d));
      }
      await tester.pumpAndSettle();

      expect(unlocked, isTrue);
    });

    testWidgets('SettingsScreen verifies biometrics before saving preference and stores only boolean', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'admin_biometrics_enabled': false,
      });

      final fakeAuth = _FakeLocalAuth()
        ..canCheckResult = true
        ..isSupportedResult = true
        ..availableResult = [BiometricType.strong]
        ..authenticateResult = false; // First toggle attempt fails/cancelled

      final bioService = BiometricService(localAuth: fakeAuth, isWebOverride: false);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: _StubAuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(initialSetting: 'Dark', loadOnInit: false),
            ),
            ChangeNotifierProvider<LanguageProvider>.value(value: _StubLanguageProvider()),
            ChangeNotifierProvider<AiAssistantProvider>.value(value: _StubAiProvider()),
            ChangeNotifierProvider<DashboardProvider>.value(value: _StubDashboardProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: SettingsScreen(
              biometricService: bioService,
              isWebOverride: false,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final bioSwitchFinder = find.widgetWithText(SwitchListTile, 'Fingerprint Authentication');
      await tester.scrollUntilVisible(bioSwitchFinder, 200);
      await tester.tap(bioSwitchFinder);
      await tester.pumpAndSettle();

      final prefsAfterCancel = await SharedPreferences.getInstance();
      expect(prefsAfterCancel.getBool('admin_biometrics_enabled'), false);

      // Succeed on next biometric scan
      fakeAuth.authenticateResult = true;
      await tester.tap(bioSwitchFinder);
      await tester.pumpAndSettle();

      final prefsAfterSuccess = await SharedPreferences.getInstance();
      expect(prefsAfterSuccess.getBool('admin_biometrics_enabled'), true);
      expect(prefsAfterSuccess.getKeys().any((k) => k.contains('template')), isFalse);
    });
  });
}
