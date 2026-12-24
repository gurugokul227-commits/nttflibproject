import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_constants.dart';
import '../providers/auth_provider.dart';
import '../services/app_lock_controller.dart';
import '../services/biometric_service.dart';
import '../theme/app_theme.dart';
import '../widgets/user_avatar.dart';

class AppLockScreen extends StatefulWidget {
  final VoidCallback? onUnlocked;
  final bool isResumeLock;
  final BiometricService? biometricService;
  final bool? isWebOverride;
  final Future<void> Function()? onSignOutOverride;

  const AppLockScreen({
    super.key,
    this.onUnlocked,
    this.isResumeLock = false,
    this.biometricService,
    this.isWebOverride,
    this.onSignOutOverride,
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen>
    with SingleTickerProviderStateMixin {
  String _enteredPin = '';
  String _savedPin = '';
  bool _biometricsEnabled = false;
  bool _isLoadingConfig = true;
  bool _hasDeviceCredentialFallback = false;
  bool _isBiometricLockedOut = false;
  String _adminName = 'Admin';
  String _adminPhoto = '';
  bool _isAuthenticatingBiometrics = false;
  bool _showPinPad = false;
  String? _errorMessage;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  BiometricService get _biometricService =>
      widget.biometricService ?? BiometricService.instance;

  bool get _isWeb => widget.isWebOverride ?? kIsWeb;
  bool get _hasAppPin => _savedPin.isNotEmpty;

  @override
  void initState() {
    super.initState();
    AppLockController.instance.markLockScreenShown();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _shakeAnimation = Tween<double>(begin: 0.0, end: 12.0)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController);

    _loadSecurityConfig();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _loadSecurityConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString('admin_pin_code') ?? '';
    final biometrics =
        _isWeb ? false : (prefs.getBool('admin_biometrics_enabled') ?? false);
    final name = prefs.getString('admin_name') ?? 'Admin';
    final photo = prefs.getString('admin_photo') ?? '';

    BiometricCapabilities? caps;
    if (biometrics && !_isWeb) {
      caps = await _biometricService.checkCapabilities();
    }

    if (!mounted) return;

    setState(() {
      _savedPin = pin;
      _biometricsEnabled = biometrics;
      _hasDeviceCredentialFallback = caps?.hasDeviceCredentialFallback ?? false;
      _adminName = name;
      _adminPhoto = photo;
      _isLoadingConfig = false;
      // Show App PIN pad initially ONLY when biometrics is disabled (or on Web) and an App PIN exists.
      _showPinPad = !biometrics && pin.isNotEmpty;
    });

    if (biometrics && !_isWeb) {
      await _authenticateWithBiometrics(allowDeviceCredential: true);
    }
  }

  Future<void> _authenticateWithBiometrics({
    bool allowDeviceCredential = true,
  }) async {
    if (_isWeb) {
      if (_hasAppPin) {
        setState(() => _showPinPad = true);
      }
      return;
    }
    if (_isAuthenticatingBiometrics) return;

    setState(() {
      _isAuthenticatingBiometrics = true;
      _errorMessage = null;
    });

    final result = await _biometricService.authenticateForUnlock(
      localizedReason: 'Authenticate with your fingerprint or device lock to unlock NTTF BookSphere',
      allowDeviceCredential: allowDeviceCredential,
    );

    if (!mounted) return;

    if (result.isSuccess) {
      setState(() => _isAuthenticatingBiometrics = false);
      _unlockApp();
      return;
    }

    final caps = await _biometricService.checkCapabilities();
    if (!mounted) return;

    setState(() {
      _isAuthenticatingBiometrics = false;
      _hasDeviceCredentialFallback = caps.hasDeviceCredentialFallback;
      _isBiometricLockedOut = result.isLockout;
      if (result.status != BiometricAuthStatus.inProgress) {
        _errorMessage = result.message;
      }
      // Keep the user on the lock UI; never trap them in an empty PIN pad.
      if (!_hasAppPin) {
        _showPinPad = false;
      }
    });
  }

  void _onKeyPress(String digit) {
    if (!_hasAppPin || _enteredPin.length >= 6) return;

    HapticFeedback.lightImpact();
    setState(() {
      _enteredPin += digit;
      _errorMessage = null;
    });

    if (_enteredPin.length == 6) {
      _verifyPin();
    }
  }

  void _onBackspace() {
    if (_enteredPin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      _errorMessage = null;
    });
  }

  void _verifyPin() {
    if (!_hasAppPin) return;
    if (_enteredPin == _savedPin) {
      HapticFeedback.mediumImpact();
      _unlockApp();
    } else {
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0.0);
      setState(() {
        _errorMessage = 'Incorrect PIN. Please try again.';
        _enteredPin = '';
      });
    }
  }

  void _unlockApp() {
    AppLockController.instance.markUnlocked();
    if (widget.onUnlocked != null) {
      widget.onUnlocked!();
    } else if (widget.isResumeLock && Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/dashboard');
    }
  }

  Future<void> _handleSignOut() async {
    if (widget.onSignOutOverride != null) {
      await widget.onSignOutOverride!();
      return;
    }
    try {
      await context.read<AuthProvider>().signOut();
    } catch (_) {
      // Fall through to login navigation even if provider absent in isolated tests.
    }
    AppLockController.instance.setUserSessionActive(false);
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final bgColor = isDark ? AppConstants.darkBgMain : Colors.white;
    final cardColor = isDark ? AppConstants.darkCard : const Color(0xFFF8FAFC);
    final borderColor = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subColor = AppTheme.secondaryText(context);
    final accentColor = AppTheme.accentBlue(context);
    final errorFg = AppTheme.errorText(context);
    final errorBg = AppTheme.errorBg(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: _isLoadingConfig
              ? Center(
                  child: CircularProgressIndicator(color: accentColor),
                )
              : CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                        const SizedBox(height: 12),

                        // Top: Avatar + Welcome Text
                        Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: accentColor,
                                  width: 2.2,
                                ),
                              ),
                              child: UserAvatar(
                                displayName: _adminName,
                                photoUrl: _adminPhoto,
                                radius: 36,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Welcome, $_adminName',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _showPinPad
                                  ? 'Enter your 6-digit security PIN'
                                  : _isBiometricLockedOut
                                      ? 'Biometric sensor is temporarily locked'
                                      : 'Verify with fingerprint or device lock to continue',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: subColor),
                            ),
                          ],
                        ),

                        // Center: PIN Indicator Dots OR Biometric Prompt Card
                        if (_showPinPad && _hasAppPin) ...[
                          Column(
                            children: [
                              AnimatedBuilder(
                                animation: _shakeAnimation,
                                builder: (context, child) {
                                  return Transform.translate(
                                    offset: Offset(_shakeAnimation.value, 0),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: List.generate(6, (index) {
                                        final isFilled =
                                            index < _enteredPin.length;
                                        return Container(
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                          ),
                                          width: 16,
                                          height: 16,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isFilled
                                                ? accentColor
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: isFilled
                                                  ? accentColor
                                                  : borderColor,
                                              width: 2,
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  );
                                },
                              ),
                              if (_errorMessage != null) ...[
                                const SizedBox(height: 14),
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: errorFg,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ] else ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 24,
                            ),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: _isAuthenticatingBiometrics
                                      ? null
                                      : () => _authenticateWithBiometrics(
                                            allowDeviceCredential: true,
                                          ),
                                  borderRadius: BorderRadius.circular(48),
                                  child: Container(
                                    width: 88,
                                    height: 88,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: accentColor.withValues(alpha: 0.12),
                                      border: Border.all(
                                        color: accentColor.withValues(
                                          alpha: 0.6,
                                        ),
                                        width: 1.8,
                                      ),
                                    ),
                                    child: _isAuthenticatingBiometrics
                                        ? Center(
                                            child: SizedBox(
                                              width: 30,
                                              height: 30,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                color: accentColor,
                                              ),
                                            ),
                                          )
                                        : Icon(
                                            _isBiometricLockedOut
                                                ? Icons.lock_clock_rounded
                                                : Icons.fingerprint_rounded,
                                            size: 48,
                                            color: accentColor,
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _isAuthenticatingBiometrics
                                        ? null
                                        : () => _authenticateWithBiometrics(
                                              allowDeviceCredential: true,
                                            ),
                                    icon: Icon(
                                      _isBiometricLockedOut ||
                                              _hasDeviceCredentialFallback
                                          ? Icons.verified_user_rounded
                                          : Icons.fingerprint_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _isBiometricLockedOut &&
                                              _hasDeviceCredentialFallback
                                          ? 'Unlock with Device PIN / Password'
                                          : _errorMessage != null
                                              ? 'Retry Biometric Unlock'
                                              : 'Unlock with Fingerprint',
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: accentColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_hasAppPin) ...[
                                  const SizedBox(height: 10),
                                  TextButton.icon(
                                    onPressed: () => setState(() {
                                      _errorMessage = null;
                                      _showPinPad = true;
                                    }),
                                    icon: const Icon(Icons.pin_rounded, size: 18),
                                    label: const Text('Use 6-Digit App PIN'),
                                  ),
                                ],
                                if (_errorMessage != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: errorBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: errorFg.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      _errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: errorFg,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        // Bottom: Numeric Keypad (if PIN pad is active) + Sign Out
                        if (_showPinPad && _hasAppPin)
                          Column(
                            children: [
                              _buildKeypadRow(['1', '2', '3'], context),
                              const SizedBox(height: 14),
                              _buildKeypadRow(['4', '5', '6'], context),
                              const SizedBox(height: 14),
                              _buildKeypadRow(['7', '8', '9'], context),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  SizedBox(
                                    width: 72,
                                    height: 72,
                                    child: _biometricsEnabled && !_isWeb
                                        ? IconButton(
                                            tooltip: 'Use Fingerprint',
                                            icon: Icon(
                                              Icons.fingerprint_rounded,
                                              size: 32,
                                              color: accentColor,
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _showPinPad = false;
                                              });
                                              _authenticateWithBiometrics(
                                                allowDeviceCredential: true,
                                              );
                                            },
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                  _buildKeypadButton('0', context),
                                  SizedBox(
                                    width: 72,
                                    height: 72,
                                    child: IconButton(
                                      tooltip: 'Backspace',
                                      icon: Icon(
                                        Icons.backspace_outlined,
                                        size: 24,
                                        color: textColor,
                                      ),
                                      onPressed: _onBackspace,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextButton.icon(
                                onPressed: _handleSignOut,
                                icon: Icon(
                                  Icons.logout_rounded,
                                  size: 16,
                                  color: subColor,
                                ),
                                label: Text(
                                  'Sign out of account',
                                  style: TextStyle(color: subColor, fontSize: 12),
                                ),
                              ),
                            ],
                          )
                        else
                          TextButton.icon(
                            onPressed: _handleSignOut,
                            icon: Icon(
                              Icons.logout_rounded,
                              size: 16,
                              color: subColor,
                            ),
                            label: Text(
                              'Sign out of account',
                              style: TextStyle(color: subColor, fontSize: 12.5),
                            ),
                          ),

                        const SizedBox(height: 8),
                      ],
                    ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys, BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map((k) => _buildKeypadButton(k, context)).toList(),
    );
  }

  Widget _buildKeypadButton(String digit, BuildContext context) {
    final btnBg = AppTheme.isDark(context)
        ? AppConstants.darkCard
        : const Color(0xFFF8FAFC);
    final textColor = AppTheme.headingText(context);
    final borderColor = AppTheme.borderSubtle(context);

    return InkWell(
      onTap: () => _onKeyPress(digit),
      borderRadius: BorderRadius.circular(36),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: btnBg,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor),
        ),
        child: Center(
          child: Text(
            digit,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

