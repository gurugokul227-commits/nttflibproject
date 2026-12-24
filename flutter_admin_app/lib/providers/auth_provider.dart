import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AdminUser? _currentAdmin;
  bool _isLoading = false;
  String? _errorMessage;

  AdminUser? get currentAdmin => _currentAdmin;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentAdmin != null;

  static const String _kLoggedIn = 'admin_is_logged_in';
  static const String _kUid = 'admin_uid';
  static const String _kEmail = 'admin_email';
  static const String _kName = 'admin_name';
  static const String _kRole = 'admin_role';
  static const String _kBranch = 'admin_branch';
  static const String _kPhoto = 'admin_photo';
  static const String _kPhone = 'admin_phone';

  AuthProvider() {
    _initAuthListener();
  }

  void _initAuthListener() {
    _authService.authStateChanges.listen((user) async {
      if (user != null) {
        final profile = await _authService.getAdminProfile(user.uid);
        if (profile != null) {
          _currentAdmin = profile;
          await _saveSession(profile);
          notifyListeners();
        }
      }
    });
  }

  Future<void> _saveSession(AdminUser admin) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kLoggedIn, true);
      await prefs.setString(_kUid, admin.uid);
      await prefs.setString(_kEmail, admin.email);
      await prefs.setString(_kName, admin.displayName);
      await prefs.setString(_kRole, admin.role);
      await prefs.setString(_kBranch, admin.branch);
      await prefs.setString(_kPhoto, admin.photoURL);
      await prefs.setString(_kPhone, admin.phone);
    } catch (e) {
      debugPrint('[AuthProvider] Error saving session: $e');
    }
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kLoggedIn, false);
      await prefs.remove(_kUid);
      await prefs.remove(_kEmail);
      await prefs.remove(_kName);
      await prefs.remove(_kRole);
      await prefs.remove(_kBranch);
      await prefs.remove(_kPhoto);
      await prefs.remove(_kPhone);
    } catch (e) {
      debugPrint('[AuthProvider] Error clearing session: $e');
    }
  }

  /// Automatically keeps the admin logged in persistently across app launches
  Future<bool> checkAutoLogin() async {
    if (_currentAdmin != null) return true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_kLoggedIn) ?? false;
      final savedUid = prefs.getString(_kUid);

      if (isLoggedIn && savedUid != null && savedUid.isNotEmpty) {
        final cachedEmail = prefs.getString(_kEmail) ?? '';
        final cachedName = prefs.getString(_kName) ?? 'Admin';
        final cachedRole = prefs.getString(_kRole) ?? 'Admin';
        final cachedBranch = prefs.getString(_kBranch) ?? 'BTC';
        final cachedPhoto = prefs.getString(_kPhoto) ?? '';
        final cachedPhone = prefs.getString(_kPhone) ?? '';

        _currentAdmin = AdminUser(
          uid: savedUid,
          email: cachedEmail,
          displayName: cachedName,
          role: cachedRole,
          branch: cachedBranch,
          photoURL: cachedPhoto,
          phone: cachedPhone,
        );
        notifyListeners();

        // Refresh profile in background asynchronously
        _refreshProfileInBackground(savedUid);
        return true;
      }

      // Check pending Web OAuth redirect result (for standalone PWAs where popups are blocked)
      if (kIsWeb) {
        try {
          final redirectAdmin = await _authService.completeWebRedirectSignIn();
          if (redirectAdmin != null) {
            _errorMessage = null;
            _currentAdmin = redirectAdmin;
            await _saveSession(redirectAdmin);
            notifyListeners();
            return true;
          }
        } catch (e) {
          _errorMessage = 'Authentication error: $e';
          _currentAdmin = null;
          notifyListeners();
          return false;
        }
      }

      // Check native Firebase currentUser if SharedPreferences was empty
      final fbUser = _authService.currentUser;
      if (fbUser != null) {
        final profile = await _authService.getAdminProfile(fbUser.uid);
        if (profile != null &&
            (profile.role.toLowerCase() == 'admin' ||
                profile.role.toLowerCase() == 'sub admin')) {
          _currentAdmin = profile;
          await _saveSession(profile);
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('[AuthProvider] checkAutoLogin error: $e');
    }

    _currentAdmin = null;
    return false;
  }

  void _refreshProfileInBackground(String uid) async {
    try {
      final fresh = await _authService.getAdminProfile(uid);
      if (fresh != null) {
        _currentAdmin = fresh;
        await _saveSession(fresh);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AuthProvider] Background profile refresh error: $e');
    }
  }

  /// Sign In with Google
  Future<bool> signInWithGoogle({String? preferredEmail}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final admin = await _authService.signInWithGoogle(preferredEmail: preferredEmail);
      if (admin != null) {
        _currentAdmin = admin;
        await _saveSession(admin);
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Authentication error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Get list of all registered administrators from Firestore for quick Google account switch
  Future<List<AdminUser>> getAvailableAdmins() async {
    return await _authService.getAvailableAdmins();
  }

  /// Update Admin Profile
  Future<void> updateProfile({
    String? displayName,
    String? phone,
    String? branch,
    String? photoURL,
  }) async {
    if (_currentAdmin == null) return;

    final updated = _currentAdmin!.copyWith(
      displayName: displayName ?? _currentAdmin!.displayName,
      phone: phone ?? _currentAdmin!.phone,
      branch: branch ?? _currentAdmin!.branch,
      photoURL: photoURL ?? _currentAdmin!.photoURL,
    );

    await _authService.updateAdminProfile(updated);
    _currentAdmin = updated;
    await _saveSession(updated);
    notifyListeners();
  }

  /// Sign Out - Only explicit logout clears the saved session
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    await _authService.signOut();
    _currentAdmin = null;
    await _clearSession();

    _isLoading = false;
    notifyListeners();
  }
}
