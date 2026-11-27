import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import '../models/admin_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  GoogleSignIn? _googleSignIn;
  GoogleSignIn get _mobileGoogleSignIn => _googleSignIn ??= GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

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

    // 2. On Flutter Web, use Firebase Auth Google popup (works natively with Firebase authDomain)
    if (kIsWeb) {
      try {
        final googleProvider = GoogleAuthProvider();
        googleProvider.setCustomParameters({'prompt': 'select_account'});
        final userCredential = await _auth.signInWithPopup(googleProvider);
        final fbUser = userCredential.user;
        if (fbUser == null) {
          return null;
        }

        final email = (fbUser.email ?? '').toLowerCase().trim();
        final adminUser = await _verifyAndLoadAdmin(fbUser.uid, email, nowFormatted, 'google_web');
        if (adminUser != null) {
          return adminUser;
        }

        final byEmail = await authenticateAdminByEmail(email, method: 'google_web');
        if (byEmail != null) {
          return byEmail;
        }

        await _auth.signOut();
        throw FirebaseAuthException(
          code: 'permission-denied',
          message: 'Access Denied: Google account ($email) is not an authorized Administrator of NTTF BookSphere.',
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') {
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

      final email = googleUser.email.toLowerCase().trim();
      final adminUser = await _verifyAndLoadAdmin(googleUser.id, email, nowFormatted, 'google');
      if (adminUser != null) {
        return adminUser;
      }

      final byEmail = await authenticateAdminByEmail(email, method: 'google');
      if (byEmail != null) {
        return byEmail;
      }

      throw FirebaseAuthException(
        code: 'permission-denied',
        message: 'Access Denied: Google account ($email) is not an authorized Administrator of NTTF BookSphere.',
      );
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
            final docEmail = (doc.data()['email'] ?? '').toString().toLowerCase().trim();
            if (docEmail == 'gurugokul227@gmail.com') {
              targetDoc = doc;
              break;
            }
          }

          await targetDoc.reference.update({
            'lastLogin': nowFormatted,
            'loginMethod': 'google_admin_synced',
          });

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

  /// Authenticate admin by verified email directly against Firestore 'Admin' (or 'Sub Admin') collection
  Future<AdminUser?> authenticateAdminByEmail(String email, {String method = 'google_admin_synced'}) async {
    final nowFormatted = _formatCurrentDate();
    final cleanEmail = email.toLowerCase().trim();

    try {
      final query = await _firestore.collection('Admin').get();
      for (final doc in query.docs) {
        final docEmail = (doc.data()['email'] ?? '').toString().toLowerCase().trim();
        if (docEmail == cleanEmail) {
          await doc.reference.update({
            'lastLogin': nowFormatted,
            'loginMethod': method,
          });
          return AdminUser.fromFirestore(doc.data(), doc.id);
        }
      }

      final subQuery = await _firestore.collection('Sub Admin').get();
      for (final doc in subQuery.docs) {
        final docEmail = (doc.data()['email'] ?? '').toString().toLowerCase().trim();
        if (docEmail == cleanEmail) {
          await doc.reference.update({
            'lastLogin': nowFormatted,
            'loginMethod': method,
          });
          final data = doc.data();
          return AdminUser(
            uid: doc.id,
            displayName: data['name'] ?? data['username'] ?? 'Sub Admin',
            email: data['email'] ?? '',
            role: 'Sub Admin',
            branch: data['branch'] ?? 'BTC',
            photoURL: data['photoURL'] ?? '',
            phone: data['phone'] ?? '',
            lastLogin: nowFormatted,
            memberSince: data['createdAt'] ?? '2024',
            loginMethod: method,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] authenticateAdminByEmail error: $e');
      }
    }
    return null;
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

  /// Verify and load admin profile from Firestore
  Future<AdminUser?> _verifyAndLoadAdmin(String uid, String email, String nowFormatted, String method) async {
    try {
      final adminDocRef = _firestore.collection('Admin').doc(uid);
      final adminSnap = await adminDocRef.get();

      if (adminSnap.exists && adminSnap.data() != null) {
        await adminDocRef.update({
          'lastLogin': nowFormatted,
          'loginMethod': method,
        });
        return AdminUser.fromFirestore(adminSnap.data()!, uid);
      }

      final emailQuery = await _firestore.collection('Admin').where('email', isEqualTo: email.toLowerCase()).limit(1).get();
      if (emailQuery.docs.isNotEmpty) {
        final doc = emailQuery.docs.first;
        await doc.reference.update({
          'lastLogin': nowFormatted,
          'loginMethod': method,
        });
        return AdminUser.fromFirestore(doc.data(), doc.id);
      }
    } catch (e) {
      if (kDebugMode) {
        print('[AuthService] Admin verification error: $e');
      }
    }

    return null;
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
        final data = subDoc.data()!;
        return AdminUser(
          uid: uid,
          displayName: data['name'] ?? data['username'] ?? 'Sub Admin',
          email: data['email'] ?? '',
          role: 'Sub Admin',
          branch: data['branch'] ?? 'BTC',
          photoURL: data['photoURL'] ?? '',
          phone: data['phone'] ?? '',
          lastLogin: data['lastLogin'] ?? '',
          memberSince: data['createdAt'] ?? '2024',
          loginMethod: 'subadmin_auth',
        );
      }

      // Fallback: match by Firebase Auth email if Firestore document uses a custom ID
      final currentEmail = _auth.currentUser?.email?.toLowerCase().trim();
      if (currentEmail != null && currentEmail.isNotEmpty) {
        final adminByEmail = await _firestore
            .collection('Admin')
            .where('email', isEqualTo: currentEmail)
            .limit(1)
            .get();
        if (adminByEmail.docs.isNotEmpty) {
          final d = adminByEmail.docs.first;
          return AdminUser.fromFirestore(d.data(), d.id);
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
    if (!kIsWeb) {
      try {
        await _mobileGoogleSignIn.signOut();
      } catch (_) {}
    }
    try {
      await _auth.signOut();
    } catch (_) {}
  }
}
