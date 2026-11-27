import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_user.dart';
import '../providers/ai_assistant_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/pwa_service.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/user_avatar.dart';
import '../services/app_update_service.dart';
import '../widgets/app_update_dialog.dart';
import 'admin_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  // App Security (PIN & Biometrics)
  bool _pinEnabled = false;
  String _savedPin = '';
  bool _biometricsEnabled = false;

  // Notifications
  bool _notifyBookRequests = true;
  bool _notifyDueReminders = true;
  bool _notifyNewArrivals = true;
  bool _notifySoundAlerts = true;

  // Privacy & Lock
  String _lockTimeout = '15 min';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final auth = context.read<AuthProvider>();
    final adminUid = auth.currentAdmin?.uid;

    setState(() {
      _savedPin = prefs.getString('admin_pin_code') ?? '';
      _pinEnabled = _savedPin.isNotEmpty;
      _biometricsEnabled = prefs.getBool('admin_biometrics_enabled') ?? false;
      _notifyBookRequests = prefs.getBool('admin_notify_requests') ?? true;
      _notifyDueReminders = prefs.getBool('admin_notify_dues') ?? true;
      _notifyNewArrivals = prefs.getBool('admin_notify_arrivals') ?? true;
      _notifySoundAlerts = prefs.getBool('admin_notify_sound') ?? true;
      _lockTimeout = prefs.getString('admin_lock_timeout') ?? '15 min';
    });

    // Also sync security settings from Firestore if available
    if (adminUid != null && adminUid.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance.collection('Admin').doc(adminUid).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          final firestorePin = data['securityPin'] as String?;
          final firestoreBio = data['biometricsEnabled'] as bool?;

          if (firestorePin != null && firestorePin.isNotEmpty && firestorePin != _savedPin) {
            await prefs.setString('admin_pin_code', firestorePin);
            setState(() {
              _savedPin = firestorePin;
              _pinEnabled = true;
            });
          }

          if (firestoreBio != null && firestoreBio != _biometricsEnabled) {
            await prefs.setBool('admin_biometrics_enabled', firestoreBio);
            setState(() {
              _biometricsEnabled = firestoreBio;
            });
          }
        }
      } catch (e) {
        debugPrint('[Settings] Firestore security sync error: $e');
      }
    }
  }

  Future<void> _savePreference(String key, dynamic val) async {
    final prefs = await SharedPreferences.getInstance();
    if (val is bool) await prefs.setBool(key, val);
    if (val is String) await prefs.setString(key, val);
  }

  Future<void> _recordSecurityToFirestore({String? pin, bool? biometrics}) async {
    final auth = context.read<AuthProvider>();
    final adminUid = auth.currentAdmin?.uid;
    if (adminUid == null || adminUid.isEmpty) return;

    final Map<String, dynamic> updateData = {
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (pin != null) updateData['securityPin'] = pin;
    if (biometrics != null) updateData['biometricsEnabled'] = biometrics;

    try {
      await FirebaseFirestore.instance.collection('Admin').doc(adminUid).update(updateData);
    } catch (e) {
      debugPrint('[Settings] Failed to record security to Firestore: $e');
    }
  }

  void _openPinSetupModal() {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.lock_outline_rounded, color: Color(0xFF2563EB)),
            SizedBox(width: 8),
            Text('Set 6-Digit PIN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter a 6-digit numeric PIN to secure NTTF BookSphere. This PIN will be saved in Firebase and requested when opening the app.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '• • • • • •',
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              final pin = pinController.text.trim();
              if (pin.length != 6 || int.tryParse(pin) == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN must be exactly 6 numeric digits!')),
                );
                return;
              }

              await _savePreference('admin_pin_code', pin);
              await _recordSecurityToFirestore(pin: pin);

              setState(() {
                _savedPin = pin;
                _pinEnabled = true;
              });

              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ 6-digit PIN saved locally & recorded in Firebase!'),
                    backgroundColor: Color(0xFF10B981),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Enable PIN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _removePin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('admin_pin_code');
    await _recordSecurityToFirestore(pin: '');

    setState(() {
      _savedPin = '';
      _pinEnabled = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('App Lock PIN removed from device and Firebase.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleToggleBiometrics(bool val) async {
    if (kIsWeb) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fingerprint lock is available on Android mobile devices. Use a 6-digit PIN on Web.'),
            backgroundColor: Color(0xFF2563EB),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (val) {
      // Check if device supports biometrics
      final canCheck = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!canCheck) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Fingerprint or Biometrics is not supported on this device.'),
              backgroundColor: Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
    }

    setState(() => _biometricsEnabled = val);
    await _savePreference('admin_biometrics_enabled', val);
    await _recordSecurityToFirestore(biometrics: val);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(val
              ? '✅ Fingerprint Lock enabled and recorded in Firebase!'
              : 'Fingerprint Lock disabled.'),
          backgroundColor: val ? const Color(0xFF10B981) : const Color(0xFF64748B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAboutDialogCustom() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.school, color: Color(0xFF2563EB)),
            ),
            const SizedBox(width: 10),
            const Text('NTTF Book Sphere', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Digital Library Management System designed and engineered for NTTF Bangalore (BTC Campus).',
              style: TextStyle(color: Color(0xFF475569), fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            const Text('Project Information', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B))),
            const SizedBox(height: 4),
            const Text('• Version: 1.0.0 (Release)\n• Campus: NTTF Bangalore (BTC)\n• Framework: Flutter 3.47 + Firebase', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            const SizedBox(height: 14),
            const Text('Development Team', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B))),
            const SizedBox(height: 4),
            const Text('• Guru Gokul Reddy R\n• Siddharth P\n• Sinchana H R\n• Shreya K', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 8),
            Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          ],
        ),
        content: const Text(
          'Are you sure you want to sign out of the NTTF Book Sphere Admin portal?',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<AuthProvider>().signOut();
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
              }
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = auth.currentAdmin;
    final aiProv = context.watch<AiAssistantProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final langProv = context.watch<LanguageProvider>();

    final displayName = admin?.displayName.isNotEmpty == true ? admin!.displayName : 'Guru Gokul Reddy R';
    final email = admin?.email.isNotEmpty == true ? admin!.email : 'guru.gokul.reddy@nttf.ac.in';
    final branch = admin?.branch.isNotEmpty == true ? admin!.branch : 'BTC';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const CustomAppBar(title: 'Settings'),
      drawer: const CustomNavDrawer(currentRoute: '/settings'),
      // Fix for Image 4: Bottom Navigation Bar is now properly shown!
      bottomNavigationBar: const CustomBottomNav(currentIndex: -1),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TOP PROFILE & PERSONAL INFORMATION CARD
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color ?? Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      UserAvatar(
                        photoUrl: admin?.photoURL,
                        displayName: displayName,
                        radius: 28,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFF2563EB),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 10),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE9FE),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                branch,
                                style: const TextStyle(
                                  color: Color(0xFF6D28D9),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => EditProfileScreen(
                            admin: admin ??
                                AdminUser(
                                  uid: 'temp',
                                  displayName: displayName,
                                  email: email,
                                  branch: branch,
                                ),
                          ),
                        ),
                      );
                    },
                    child: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. LANGUAGE SELECTION (English, Kannada, Hindi)
            _buildSectionCard(
              title: 'Language Selection',
              icon: Icons.language_rounded,
              child: Column(
                children: [
                  _buildLanguageItem('en', 'English (Official / Recommended)', langProv, aiProv),
                  const Divider(height: 14),
                  _buildLanguageItem('kn', 'ಕನ್ನಡ (Kannada)', langProv, aiProv),
                  const Divider(height: 14),
                  _buildLanguageItem('hi', 'हिन्दी (Hindi)', langProv, aiProv),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 3. APP SECURITY (PIN & Fingerprint Biometric Authentication)
            _buildSectionCard(
              title: 'App Security',
              icon: Icons.shield_rounded,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '6-Digit PIN App Lock',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          Text(
                            _pinEnabled ? 'Enabled & Recorded in Firebase' : 'Not configured (Optional)',
                            style: TextStyle(
                              color: _pinEnabled ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      _pinEnabled
                          ? Row(
                              children: [
                                TextButton(
                                  onPressed: _openPinSetupModal,
                                  child: const Text('Change', style: TextStyle(color: Color(0xFF2563EB), fontSize: 12)),
                                ),
                                TextButton(
                                  onPressed: _removePin,
                                  child: const Text('Remove', style: TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
                                ),
                              ],
                            )
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: _openPinSetupModal,
                              child: const Text('Set PIN', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                    ],
                  ),
                  const Divider(height: 18),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fingerprint Authentication', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Ask device fingerprint directly on app open (Recorded in Firebase)', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                    value: _biometricsEnabled,
                    activeColor: const Color(0xFF2563EB),
                    onChanged: (val) => _handleToggleBiometrics(val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. APPEARANCE SETTINGS (Light / Dark / System)
            _buildSectionCard(
              title: 'Appearance Settings',
              icon: Icons.palette_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select application theme mode (Saved to Firebase):', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildThemeOption('Light', Icons.light_mode_outlined, themeProv),
                      const SizedBox(width: 8),
                      _buildThemeOption('Dark', Icons.dark_mode_outlined, themeProv),
                      const SizedBox(width: 8),
                      _buildThemeOption('System', Icons.settings_brightness_outlined, themeProv),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 5. NOTIFICATION PREFERENCES (Cleaned up: Removed Test Notification button)
            _buildSectionCard(
              title: 'Notification Preferences',
              icon: Icons.notifications_active_outlined,
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Book Request Alerts', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Real-time alerts when students submit book requests', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                    value: _notifyBookRequests,
                    activeColor: const Color(0xFF2563EB),
                    onChanged: (val) {
                      setState(() => _notifyBookRequests = val);
                      _savePreference('admin_notify_requests', val);
                    },
                  ),
                  const Divider(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Due Book Reminders', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Alerts when issued books reach overdue threshold', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                    value: _notifyDueReminders,
                    activeColor: const Color(0xFF2563EB),
                    onChanged: (val) {
                      setState(() => _notifyDueReminders = val);
                      _savePreference('admin_notify_dues', val);
                    },
                  ),
                  const Divider(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('New Book & Material Alerts', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Notification upon batch syllabus upload', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                    value: _notifyNewArrivals,
                    activeColor: const Color(0xFF2563EB),
                    onChanged: (val) {
                      setState(() => _notifyNewArrivals = val);
                      _savePreference('admin_notify_arrivals', val);
                    },
                  ),
                  const Divider(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sound Alerts & Vibration', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Audible chime and haptics for high priority notices', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                    value: _notifySoundAlerts,
                    activeColor: const Color(0xFF2563EB),
                    onChanged: (val) {
                      setState(() => _notifySoundAlerts = val);
                      _savePreference('admin_notify_sound', val);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 6. PRIVACY & SECURITY
            _buildSectionCard(
              title: 'Privacy & Security',
              icon: Icons.lock_outline_rounded,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Inactivity Lock Timeout', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      DropdownButton<String>(
                        value: _lockTimeout,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 'Immediate', child: Text('Immediate')),
                          DropdownMenuItem(value: '5 min', child: Text('5 min')),
                          DropdownMenuItem(value: '15 min', child: Text('15 min')),
                          DropdownMenuItem(value: 'Never', child: Text('Never')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _lockTimeout = val);
                            _savePreference('admin_lock_timeout', val);
                          }
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 14),
                  _buildNavActionTile('Privacy Policy', Icons.policy_outlined, () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('NTTF Book Sphere Privacy Policy: Data encrypted via Firebase Auth.')),
                    );
                  }),
                  const Divider(height: 14),
                  _buildNavActionTile('Terms of Service', Icons.gavel_rounded, () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('NTTF Book Sphere Terms of Service: Authorized NTTF campus staff only.')),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 7. ABOUT NTTF BOOK SPHERE (Notice: Python AI server section completely removed as requested in Image 2!)
            _buildSectionCard(
              title: 'About NTTF Book Sphere',
              icon: Icons.info_outline_rounded,
              child: Column(
                children: [
                  _buildAboutRow('Application', 'NTTF BookSphere Admin App'),
                  const Divider(height: 12),
                  _buildAboutRow('Tagline', 'Learn. Read. Grow.'),
                  const Divider(height: 12),
                  _buildAboutRow('Version', 'v1.0.0 (Release)'),
                  const Divider(height: 12),
                  _buildAboutRow('Campus', 'NTTF Bangalore (BTC)'),
                  const Divider(height: 12),
                  _buildAboutRow('Team', 'Guru, Siddharth, Sinchana, Shreya'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.system_update_rounded, size: 16),
                      label: const Text('Check for Updates', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      onPressed: () => _manualCheckForUpdate(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: _showAboutDialogCustom,
                      child: const Text('View Full System Credits', style: TextStyle(color: Color(0xFF2563EB), fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  if (kIsWeb)
                    ListenableBuilder(
                      listenable: PwaService.instance,
                      builder: (ctx, _) {
                        final pwa = PwaService.instance;
                        if (!pwa.canInstall || pwa.isStandalone) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF2563EB)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.install_mobile_rounded, size: 16, color: Color(0xFF2563EB)),
                              label: const Text(
                                'Install NTTF BookSphere App',
                                style: TextStyle(color: Color(0xFF2563EB), fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              onPressed: () => pwa.promptInstall(),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 8. LOGOUT BUTTON
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Sign Out of Admin Portal', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                onPressed: _confirmSignOut,
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: const Color(0xFF2563EB), size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildLanguageItem(String code, String name, LanguageProvider langProv, AiAssistantProvider aiProv) {
    final isSelected = langProv.currentLanguage == code;
    return InkWell(
      onTap: () async {
        await langProv.setLanguage(code);
        aiProv.setLanguage(code);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Language synchronized to $name'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF2563EB),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? const Color(0xFF2563EB) : null,
              ),
            ),
            if (isSelected) const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(String title, IconData icon, ThemeProvider themeProv) {
    final isSelected = themeProv.currentSetting.toLowerCase() == title.toLowerCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        onTap: () => themeProv.setTheme(title),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? const Color(0xFF1E3A8A) : const Color(0xFFEFF6FF))
                : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? const Color(0xFF2563EB) : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB)) : const Color(0xFF64748B), size: 20),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB)) : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavActionTile(String title, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: const Color(0xFF64748B)),
                const SizedBox(width: 10),
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Future<void> _manualCheckForUpdate(BuildContext context) async {
    final scaffold = ScaffoldMessenger.of(context);
    scaffold.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            SizedBox(width: 12),
            Text('Checking for app updates...'),
          ],
        ),
        duration: Duration(seconds: 1),
      ),
    );

    if (kIsWeb) {
      try {
        final hasUpdate = await PwaService.instance.checkForUpdate();
        if (!context.mounted) return;
        if (hasUpdate) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Text('Update Available', style: TextStyle(fontWeight: FontWeight.w800)),
              content: const Text(
                'A newer deployment of NTTF BookSphere Admin is downloaded and ready. Reload now to apply it.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Later'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    PwaService.instance.applyUpdate();
                  },
                  child: const Text('Update Now'),
                ),
              ],
            ),
          );
        } else {
          final ver = PwaService.instance.swVersion;
          scaffold.showSnackBar(
            SnackBar(
              content: Text(
                ver.isNotEmpty
                    ? 'NTTF BookSphere Web is up to date ($ver).'
                    : 'NTTF BookSphere Web is up to date.',
              ),
              backgroundColor: const Color(0xFF10B981),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          scaffold.showSnackBar(
            SnackBar(content: Text('Failed to check web updates: $e'), backgroundColor: Colors.red),
          );
        }
      }
      return;
    }

    try {
      final updateService = AppUpdateService.instance;
      final updateInfo = await updateService.checkRemoteUpdate();
      final installed = await updateService.getInstalledAppInfo();
      final installedCode = installed['versionCode'] as int? ?? 1;
      final currentVer = installed['versionName'] ?? '1.0.0';

      if (!context.mounted) return;

      if (updateInfo != null && updateInfo.isUpdateAvailable(installedCode)) {
        await AppUpdateDialog.show(context, updateInfo: updateInfo, isMandatory: false);
      } else {
        scaffold.showSnackBar(
          SnackBar(
            content: Text('NTTF BookSphere is up to date (v$currentVer, Build $installedCode).'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        scaffold.showSnackBar(
          SnackBar(content: Text('Failed to check updates: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
