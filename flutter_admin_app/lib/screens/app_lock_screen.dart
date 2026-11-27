import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/user_avatar.dart';

class AppLockScreen extends StatefulWidget {
  final VoidCallback? onUnlocked;

  const AppLockScreen({super.key, this.onUnlocked});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> with SingleTickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();

  String _enteredPin = '';
  String _savedPin = '';
  bool _biometricsEnabled = false;
  String _adminName = 'Admin';
  String _adminPhoto = '';
  bool _isAuthenticatingBiometrics = false;
  bool _showPinPad = false;
  String? _errorMessage;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();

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
    final biometrics = prefs.getBool('admin_biometrics_enabled') ?? false;
    final name = prefs.getString('admin_name') ?? 'Admin';
    final photo = prefs.getString('admin_photo') ?? '';

    setState(() {
      _savedPin = pin;
      _biometricsEnabled = kIsWeb ? false : biometrics;
      _adminName = name;
      _adminPhoto = photo;
      // On Web or when biometrics is disabled, show the 6-digit PIN pad directly.
      _showPinPad = kIsWeb || !biometrics;
    });

    // If fingerprint is enabled on mobile, immediately trigger native biometric prompt.
    if (!kIsWeb && biometrics) {
      _authenticateWithBiometrics();
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    if (kIsWeb) {
      setState(() => _showPinPad = true);
      return;
    }
    if (_isAuthenticatingBiometrics) return;

    try {
      final canCheck = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!canCheck) {
        setState(() => _showPinPad = true);
        return;
      }

      setState(() {
        _isAuthenticatingBiometrics = true;
        _errorMessage = null;
      });

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan your fingerprint to unlock NTTF BookSphere',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true, // Only asks fingerprint from default mobile settings
          useErrorDialogs: true,
        ),
      );

      if (!mounted) return;

      if (didAuthenticate) {
        _unlockApp();
      } else {
        // Fingerprint canceled or failed: show PIN option as fallback
        setState(() {
          _isAuthenticatingBiometrics = false;
          _showPinPad = true;
        });
      }
    } catch (e) {
      debugPrint('[AppLock] Biometric auth error: $e');
      if (mounted) {
        setState(() {
          _isAuthenticatingBiometrics = false;
          _showPinPad = true;
        });
      }
    }
  }

  void _onKeyPress(String digit) {
    if (_enteredPin.length >= 6) return;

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
    if (widget.onUnlocked != null) {
      widget.onUnlocked!();
    } else {
      Navigator.pushReplacementNamed(context, '/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SizedBox.expand(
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
                        border: Border.all(color: const Color(0xFF0284C7), width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withValues(alpha: 0.2),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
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
                          : 'Touch the fingerprint sensor to unlock',
                      style: TextStyle(fontSize: 13, color: subColor),
                    ),
                  ],
                ),

                // Center: PIN Indicator Dots OR Fingerprint Scanner graphic
                if (_showPinPad) ...[
                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(_shakeAnimation.value, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(6, (index) {
                            final isFilled = index < _enteredPin.length;
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isFilled ? const Color(0xFF0284C7) : Colors.transparent,
                                border: Border.all(
                                  color: isFilled
                                      ? const Color(0xFF0284C7)
                                      : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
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
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ] else ...[
                  // Fingerprint Focused UI
                  Column(
                    children: [
                      InkWell(
                        onTap: _authenticateWithBiometrics,
                        borderRadius: BorderRadius.circular(50),
                        child: Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF0284C7).withValues(alpha: 0.1),
                            border: Border.all(color: const Color(0xFF0284C7), width: 2),
                          ),
                          child: const Icon(Icons.fingerprint_rounded, size: 54, color: Color(0xFF0284C7)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => setState(() => _showPinPad = true),
                        icon: const Icon(Icons.pin_rounded, size: 18),
                        label: const Text('Use PIN instead', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],

                // Bottom: Numeric Keypad (if PIN pad is active)
                if (_showPinPad)
                  Column(
                    children: [
                      _buildKeypadRow(['1', '2', '3'], isDark),
                      const SizedBox(height: 14),
                      _buildKeypadRow(['4', '5', '6'], isDark),
                      const SizedBox(height: 14),
                      _buildKeypadRow(['7', '8', '9'], isDark),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Biometric prompt button (if biometrics is enabled)
                          SizedBox(
                            width: 72,
                            height: 72,
                            child: _biometricsEnabled
                                ? IconButton(
                                    icon: const Icon(Icons.fingerprint_rounded, size: 32, color: Color(0xFF0284C7)),
                                    onPressed: _authenticateWithBiometrics,
                                  )
                                : const SizedBox.shrink(),
                          ),
                          _buildKeypadButton('0', isDark),
                          SizedBox(
                            width: 72,
                            height: 72,
                            child: IconButton(
                              icon: Icon(Icons.backspace_outlined, size: 24, color: textColor),
                              onPressed: _onBackspace,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  const SizedBox(height: 40),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map((k) => _buildKeypadButton(k, isDark)).toList(),
    );
  }

  Widget _buildKeypadButton(String digit, bool isDark) {
    final btnBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return InkWell(
      onTap: () => _onKeyPress(digit),
      borderRadius: BorderRadius.circular(36),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: btnBg,
          shape: BoxShape.circle,
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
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

