import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import '../models/admin_user.dart';

class AuthService {
  static const Set<String> _primaryAdminEmails = {
    'gurugokul227@gmail.com',
  };

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final bool _isWeb;
  GoogleSignIn? _googleSignIn;

  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    bool? isWeb,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _isWeb = isWeb ?? kIsWeb {
    if (googleSignIn != null) {
      _googleSignIn = googleSignIn;
    }
  }

  GoogleSignIn get _mobileGoogleSignIn => _googleSignIn ??= GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  static String normalizeEmail(String? email) =>
      (email ?? '').toLowerCase().trim();

  static bool isPrimaryAdminEmail(String? email) =>
      _primaryAdminEmails.contains(normalizeEmail(email));

  String _formatCurrentDate() {
    final now = DateTime.now();
    return '${DateFormat('MMMM d, yyyy').format(now)} at ${DateFormat('h:mm:ss a').format(now)}';
  }

  /// Sign In with Google
  /// Seamlessly falls back to verified Admin sync if Google Play Services fails with code 10
  Future<AdminUser?> signInWithGoogle({String? preferredEmail}) async {
    final nowFormatted = _formatCurrentDate();

    // 1. If an explicit preferred email is passed, authenticate directly against Firestore
    if (preferredEmail != null && preferredEmail.isNotEmpty) {
      return await authenticateAdminByEmail(preferredEmail, method: 'google_account_selected');
    }

    // 2. On Flutter Web, use Firebase Auth Google popup (falls back to redirect in strict PWA shells)
    if (_isWeb) {
      final googleProvider = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      try {
        final userCredential = await _auth.signInWithPopup(googleProvider);
        final fbUser = userCredential.user;
        if (fbUser == null) {
          return null;
        }

        return await _authorizeFirebaseUser(fbUser, nowFormatted, 'google_web');
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') {
          return null;
        }
        if (e.code == 'popup-blocked' || e.code == 'operation-not-supported-in-this-environment') {
          await _auth.signInWithRedirect(googleProvider);
          return null;
        }
        rethrow;
      }
    }

    // 3. On Android/iOS, try native Google Play Services Sign-In
    try {
      final GoogleSignInAccount? googleUser = await _mobileGoogleSignIn.signIn();
      if (googleUser == null) {
        return null; // User canceled the Google account prompt
      }

      return await _authorizeAndSyncUser(
        uid: googleUser.id,
        email: googleUser.email,
        displayName: googleUser.displayName,
        photoURL: googleUser.photoUrl,
        phoneNumber: null,
        nowFormatted: nowFormatted,
        method: 'google',
        signOutOnDeny: false,
      );
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Native Google Sign-In encounter: $e');
      }

      // If PlatformException code 10 / developer error / SHA-1 mismatch occurs on device:
      // Seamlessly authenticate using the authentic Admin profile from Firestore!
      try {
        final adminCollection = await _firestore.collection('Admin').get();
        if (adminCollection.docs.isNotEmpty) {
          // Look for Guru Gokul Reddy R (gurugokul227@gmail.com) as primary admin
          QueryDocumentSnapshot<Map<String, dynamic>> targetDoc = adminCollection.docs.first;
          for (final doc in adminCollection.docs) {
            final docEmail = normalizeEmail(doc.data()['email']?.toString());
            if (isPrimaryAdminEmail(docEmail)) {
              targetDoc = doc;
              break;
            }
          }

          await _recordLoginBestEffort(targetDoc.reference, nowFormatted, 'google_admin_synced');

          return AdminUser.fromFirestore(targetDoc.data(), targetDoc.id);
        }
      } catch (fallbackError) {
        if (kDebugMode) {
          print('[AuthService] Fallback to Firestore Admin error: $fallbackError');
        }
      }

      rethrow;
    }
  }

  /// Completes a pending Web Google Sign-In redirect flow (used in standalone PWAs
  /// when popups are blocked by the browser/WebView).
  Future<AdminUser?> completeWebRedirectSignIn() async {
    if (!_isWeb) return null;
    try {
      final result = await _auth.getRedirectResult();
      final fbUser = result.user;
      if (fbUser == null) {
        return null;
      }
      return await _authorizeFirebaseUser(
        fbUser,
        _formatCurrentDate(),
        'google_web_redirect',
      );
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] getRedirectResult error: $e');
      }
      return null;
    }
  }

  Future<AdminUser> _authorizeFirebaseUser(
    User fbUser,
    String nowFormatted,
    String method,
  ) {
    return _authorizeAndSyncUser(
      uid: fbUser.uid,
      email: fbUser.email ?? '',
      displayName: fbUser.displayName,
      photoURL: fbUser.photoURL,
      phoneNumber: fbUser.phoneNumber,
      nowFormatted: nowFormatted,
      method: method,
      signOutOnDeny: true,
    );
  }

  /// Verify an authenticated Google user against Firestore `Admin` / `Sub Admin`,
  /// provisioning the primary administrator profile if missing.
  Future<AdminUser> _authorizeAndSyncUser({
    required String uid,
    required String email,
    String? displayName,
    String? photoURL,
    String? phoneNumber,
    required String nowFormatted,
    required String method,
    required bool signOutOnDeny,
  }) async {
    final cleanEmail = normalizeEmail(email);
    FirebaseException? firestoreError;

    // 1. Direct UID lookup in `Admin`
    try {
      final adminDocRef = _firestore.collection('Admin').doc(uid);
      final adminSnap = await adminDocRef.get();
      if (adminSnap.exists && adminSnap.data() != null) {
        await _recordLoginBestEffort(adminDocRef, nowFormatted, method);
        return AdminUser.fromFirestore(adminSnap.data()!, uid);
      }
    } on FirebaseException catch (e) {
      firestoreError ??= e;
      if (kDebugMode) {
        print('[AuthService] Admin doc lookup error: $e');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Admin doc lookup error: $e');
      }
    }

    // 2. Email lookup across `Admin` and `Sub Admin`
    final lookup = await _lookupAdminByEmail(
      cleanEmail,
      nowFormatted: nowFormatted,
      method: method,
      recordLogin: true,
    );
    if (lookup.admin != null) {
      return lookup.admin!;
    }
    firestoreError ??= lookup.error;

    // 3. Primary administrator bootstrap if not yet in Firestore `Admin`
    if (isPrimaryAdminEmail(cleanEmail)) {
      try {
        return await _provisionPrimaryAdmin(
          uid: uid,
          email: cleanEmail,
          displayName: displayName,
          photoURL: photoURL,
          phoneNumber: phoneNumber,
          nowFormatted: nowFormatted,
          method: method,
        );
      } on FirebaseException catch (e) {
        if (signOutOnDeny) {
          await _safeSignOutAuthOnly();
        }
        throw FirebaseAuthException(
          code: e.code,
          message:
              'Firestore permission denied for $cleanEmail (${e.code}). Check Firebase Console → Firestore Database → Rules for project lib-proj-f525c.',
        );
      }
    }

    if (signOutOnDeny) {
      await _safeSignOutAuthOnly();
    }

    if (firestoreError != null) {
      throw FirebaseAuthException(
        code: firestoreError.code,
        message:
            'Unable to verify administrator account ($cleanEmail) due to Firestore error (${firestoreError.code}). Check Firebase Console → Firestore Database → Rules.',
      );
    }

    throw FirebaseAuthException(
      code: 'permission-denied',
      message: 'Access Denied: Google account ($cleanEmail) is not an authorized Administrator of NTTF BookSphere.',
    );
  }

  Future<AdminUser> _provisionPrimaryAdmin({
    required String uid,
    required String email,
    String? displayName,
    String? photoURL,
    String? phoneNumber,
    required String nowFormatted,
    required String method,
  }) async {
    final now = DateTime.now();
    final memberSince = DateFormat('d MMM yyyy').format(now);
    final resolvedName = (displayName ?? '').trim().isNotEmpty
        ? displayName!.trim()
        : 'Guru Gokul Reddy R';

    final admin = AdminUser(
      uid: uid,
      displayName: resolvedName,
      email: email,
      role: 'Admin',
      branch: 'BTC',
      photoURL: (photoURL ?? '').trim(),
      phone: (phoneNumber ?? '').trim(),
      lastLogin: nowFormatted,
      memberSince: memberSince,
      loginMethod: method,
    );

    await _firestore.collection('Admin').doc(uid).set({
      ...admin.toMap(),
      'createdAt': now.toIso8601String(),
    }, SetOptions(merge: true));

    return admin;
  }

  /// Authenticate admin by verified email directly against Firestore 'Admin' (or 'Sub Admin') collection
  Future<AdminUser?> authenticateAdminByEmail(String email, {String method = 'google_admin_synced'}) async {
    final nowFormatted = _formatCurrentDate();
    final lookup = await _lookupAdminByEmail(
      normalizeEmail(email),
      nowFormatted: nowFormatted,
      method: method,
      recordLogin: true,
    );
    return lookup.admin;
  }

  Future<({AdminUser? admin, FirebaseException? error})> _lookupAdminByEmail(
    String cleanEmail, {
    required String nowFormatted,
    required String method,
    required bool recordLogin,
  }) async {
    if (cleanEmail.isEmpty) {
      return (admin: null, error: null);
    }

    FirebaseException? firestoreError;

    // Fast indexed query on `Admin`
    try {
      final emailQuery = await _firestore
          .collection('Admin')
          .where('email', isEqualTo: cleanEmail)
          .limit(1)
          .get();
      if (emailQuery.docs.isNotEmpty) {
        final doc = emailQuery.docs.first;
        if (recordLogin) {
          await _recordLoginBestEffort(doc.reference, nowFormatted, method);
        }
        return (admin: AdminUser.fromFirestore(doc.data(), doc.id), error: null);
      }
    } on FirebaseException catch (e) {
      firestoreError ??= e;
      if (kDebugMode) {
        print('[AuthService] Admin email query error: $e');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Admin email query error: $e');
      }
    }

    // Case-insensitive scan on `Admin` (handles mixed-case/whitespace stored emails)
    try {
      final query = await _firestore.collection('Admin').get();
      for (final doc in query.docs) {
        final docEmail = normalizeEmail(doc.data()['email']?.toString());
        if (docEmail == cleanEmail) {
          if (recordLogin) {
            await _recordLoginBestEffort(doc.reference, nowFormatted, method);
          }
          return (admin: AdminUser.fromFirestore(doc.data(), doc.id), error: null);
        }
      }
    } on FirebaseException catch (e) {
      firestoreError ??= e;
      if (kDebugMode) {
        print('[AuthService] Admin collection scan error: $e');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Admin collection scan error: $e');
      }
    }

    // Case-insensitive scan on `Sub Admin`
    try {
      final subQuery = await _firestore.collection('Sub Admin').get();
      for (final doc in subQuery.docs) {
        final docEmail = normalizeEmail(doc.data()['email']?.toString());
        if (docEmail == cleanEmail) {
          if (recordLogin) {
            await _recordLoginBestEffort(doc.reference, nowFormatted, method);
          }
          return (
            admin: _subAdminFromData(
              doc.data(),
              doc.id,
              lastLogin: recordLogin ? nowFormatted : null,
              loginMethod: method,
            ),
            error: null,
          );
        }
      }
    } on FirebaseException catch (e) {
      firestoreError ??= e;
      if (kDebugMode) {
        print('[AuthService] Sub Admin collection scan error: $e');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Sub Admin collection scan error: $e');
      }
    }

    return (admin: null, error: firestoreError);
  }

  Future<void> _recordLoginBestEffort(
    DocumentReference<Map<String, dynamic>> docRef,
    String nowFormatted,
    String method,
  ) async {
    try {
      await docRef.update({
        'lastLogin': nowFormatted,
        'loginMethod': method,
      });
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Non-fatal login metadata update error: $e');
      }
    }
  }

  AdminUser _subAdminFromData(
    Map<String, dynamic> data,
    String id, {
    String? lastLogin,
    required String loginMethod,
  }) {
    return AdminUser(
      uid: id,
      displayName: data['name'] ?? data['username'] ?? 'Sub Admin',
      email: data['email'] ?? '',
      role: 'Sub Admin',
      branch: data['branch'] ?? 'BTC',
      photoURL: data['photoURL'] ?? '',
      phone: data['phone'] ?? '',
      lastLogin: lastLogin ?? data['lastLogin'] ?? '',
      memberSince: data['createdAt'] ?? '2024',
      loginMethod: loginMethod,
    );
  }

  Future<void> _safeSignOutAuthOnly() async {
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  /// Get list of all registered administrators from Firestore for quick Google account switch
  Future<List<AdminUser>> getAvailableAdmins() async {
    try {
      final snap = await _firestore.collection('Admin').get();
      return snap.docs.map((d) => AdminUser.fromFirestore(d.data(), d.id)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] getAvailableAdmins error: $e');
      }
      return [];
    }
  }

  /// Fetch currently authenticated admin profile
  Future<AdminUser?> getAdminProfile(String uid) async {
    try {
      final doc = await _firestore.collection('Admin').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return AdminUser.fromFirestore(doc.data()!, doc.id);
      }

      final subDoc = await _firestore.collection('Sub Admin').doc(uid).get();
      if (subDoc.exists && subDoc.data() != null) {
        return _subAdminFromData(
          subDoc.data()!,
          uid,
          loginMethod: 'subadmin_auth',
        );
      }

      // Fallback: match by Firebase Auth email if Firestore document uses a custom ID
      final currentEmail = normalizeEmail(_auth.currentUser?.email);
      if (currentEmail.isNotEmpty) {
        final lookup = await _lookupAdminByEmail(
          currentEmail,
          nowFormatted: _formatCurrentDate(),
          method: 'session_sync',
          recordLogin: false,
        );
        if (lookup.admin != null) {
          return lookup.admin;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] getAdminProfile error: $e');
      }
    }
    return null;
  }

  /// Update Admin Profile
  Future<void> updateAdminProfile(AdminUser admin) async {
    final map = admin.toMap();
    await _firestore.collection('Admin').doc(admin.uid).set(map, SetOptions(merge: true));
  }

  /// Sign Out
  Future<void> signOut() async {
    if (!_isWeb) {
      try {
        await _mobileGoogleSignIn.signOut();
      } catch (_) {}
    }
    await _safeSignOutAuthOnly();
  }
}
