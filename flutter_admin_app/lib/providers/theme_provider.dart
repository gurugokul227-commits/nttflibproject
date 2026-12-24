import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light; // Default theme is Light as requested
  String _currentSetting = 'Light'; // 'Light', 'Dark', 'System'
  String? _adminUid;

  ThemeMode get themeMode => _themeMode;
  String get currentSetting => _currentSetting;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  ThemeProvider({String? initialSetting, bool loadOnInit = true}) {
    if (initialSetting != null) {
      _applySetting(initialSetting, notify: false);
    }
    if (loadOnInit) {
      _loadThemePreference();
    }
  }

  void setAdminUid(String? uid) {
    _adminUid = uid;
    if (uid != null && uid.isNotEmpty) {
      _syncFromFirestore(uid);
    }
  }

  Future<void> _loadThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('admin_appearance_theme') ?? 'Light';
      _applySetting(saved, notify: false);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _syncFromFirestore(String uid) async {
    try {
      final snap = await FirebaseFirestore.instance.collection('Admin').doc(uid).get();
      if (snap.exists && snap.data() != null) {
        final mode = snap.data()?['themeMode'] as String?;
        if (mode != null && mode.isNotEmpty && mode != _currentSetting) {
          _applySetting(mode);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('admin_appearance_theme', mode);
        }
      }
    } catch (_) {}
  }

  void _applySetting(String setting, {bool notify = true}) {
    _currentSetting = setting;
    switch (setting.toLowerCase()) {
      case 'dark':
        _themeMode = ThemeMode.dark;
        break;
      case 'system':
        _themeMode = ThemeMode.system;
        break;
      case 'light':
      default:
        _themeMode = ThemeMode.light;
        break;
    }
    if (notify) notifyListeners();
  }

  Future<void> setTheme(String setting) async {
    _applySetting(setting);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('admin_appearance_theme', setting);
    } catch (_) {}

    // Record in Firebase Firestore Database
    if (_adminUid != null && _adminUid!.isNotEmpty) {
      try {
        await FirebaseFirestore.instance.collection('Admin').doc(_adminUid).update({
          'themeMode': setting,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('[ThemeProvider] Firestore update error: $e');
      }
    }
  }
}

