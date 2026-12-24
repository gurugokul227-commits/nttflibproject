// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_admin_app/services/auth_service.dart';

class _InMemoryFirestore implements FirebaseFirestore {
  final Map<String, Map<String, Map<String, dynamic>>> store = {
    'Admin': {},
    'Sub Admin': {},
  };

  bool failAdminCollectionGet = false;
  bool failAdminEmailQuery = false;
  bool failAdminDocUpdate = false;
  bool failAdminDocSet = false;
  bool failSubAdminGet = false;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _InMemoryCollectionReference(this, collectionPath);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryCollectionReference
    implements CollectionReference<Map<String, dynamic>> {
  final _InMemoryFirestore db;
  @override
  final String path;

  _InMemoryCollectionReference(this.db, this.path);

  Map<String, Map<String, dynamic>> get _docs => db.store.putIfAbsent(path, () => {});

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return _InMemoryDocumentReference(db, this.path, path ?? 'auto_id');
  }

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    return _InMemoryQuery(
      db,
      path,
      field: field.toString(),
      isEqualTo: isEqualTo,
    );
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    if (path == 'Admin' && db.failAdminCollectionGet) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    if (path == 'Sub Admin' && db.failSubAdminGet) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    final list = _docs.entries
        .map((e) => _InMemoryQueryDocumentSnapshot(db, path, e.key, Map<String, dynamic>.from(e.value)))
        .toList();
    return _InMemoryQuerySnapshot(list);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryQuery implements Query<Map<String, dynamic>> {
  final _InMemoryFirestore db;
  final String path;
  final String field;
  final Object? isEqualTo;
  final int? _limit;

  _InMemoryQuery(
    this.db,
    this.path, {
    required this.field,
    required this.isEqualTo,
    int? limitCount,
  }) : _limit = limitCount;

  @override
  Query<Map<String, dynamic>> limit(int limit) {
    return _InMemoryQuery(
      db,
      path,
      field: field,
      isEqualTo: isEqualTo,
      limitCount: limit,
    );
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    if (path == 'Admin' && db.failAdminEmailQuery) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    final docs = db.store[path] ?? {};
    var matches = docs.entries
        .where((e) => e.value[field] == isEqualTo)
        .map((e) => _InMemoryQueryDocumentSnapshot(db, path, e.key, Map<String, dynamic>.from(e.value)))
        .toList();
    if (_limit != null && matches.length > _limit) {
      matches = matches.take(_limit).toList();
    }
    return _InMemoryQuerySnapshot(matches);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryDocumentReference
    implements DocumentReference<Map<String, dynamic>> {
  final _InMemoryFirestore db;
  final String collectionPath;
  @override
  final String id;

  _InMemoryDocumentReference(this.db, this.collectionPath, this.id);

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    if (collectionPath == 'Admin' && db.failAdminDocSet && db.failAdminCollectionGet) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    final data = db.store[collectionPath]?[id];
    return _InMemoryDocumentSnapshot(
      this,
      data == null ? null : Map<String, dynamic>.from(data),
    );
  }

  @override
  Future<void> update(Map<Object, Object?> data) async {
    if (collectionPath == 'Admin' && db.failAdminDocUpdate) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    final docs = db.store.putIfAbsent(collectionPath, () => {});
    final existing = docs[id];
    if (existing == null) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
    }
    for (final entry in data.entries) {
      existing[entry.key.toString()] = entry.value;
    }
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    if (collectionPath == 'Admin' && db.failAdminDocSet) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    }
    final docs = db.store.putIfAbsent(collectionPath, () => {});
    if (options?.merge == true && docs[id] != null) {
      docs[id]!.addAll(data);
    } else {
      docs[id] = Map<String, dynamic>.from(data);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryDocumentSnapshot implements DocumentSnapshot<Map<String, dynamic>> {
  @override
  final DocumentReference<Map<String, dynamic>> reference;
  final Map<String, dynamic>? _data;

  _InMemoryDocumentSnapshot(this.reference, this._data);

  @override
  String get id => reference.id;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryQueryDocumentSnapshot
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  final _InMemoryFirestore db;
  final String collectionPath;
  @override
  final String id;
  final Map<String, dynamic> _data;

  _InMemoryQueryDocumentSnapshot(this.db, this.collectionPath, this.id, this._data);

  @override
  DocumentReference<Map<String, dynamic>> get reference =>
      _InMemoryDocumentReference(db, collectionPath, id);

  @override
  bool get exists => true;

  @override
  Map<String, dynamic> data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryQuerySnapshot implements QuerySnapshot<Map<String, dynamic>> {
  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;

  _InMemoryQuerySnapshot(this.docs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUser implements User {
  @override
  final String uid;
  @override
  final String? email;
  @override
  final String? displayName;
  @override
  String? get photoURL => null;
  @override
  String? get phoneNumber => null;

  _FakeUser({
    required this.uid,
    this.email,
    this.displayName,
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserCredential implements UserCredential {
  @override
  final User? user;

  _FakeUserCredential(this.user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuth implements FirebaseAuth {
  User? signedInUser;
  User? redirectUser;
  FirebaseAuthException? popupException;
  int signOutCount = 0;
  int redirectCalls = 0;

  @override
  User? get currentUser => signedInUser;

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  Future<UserCredential> signInWithPopup(AuthProvider provider) async {
    if (popupException != null) {
      throw popupException!;
    }
    return _FakeUserCredential(signedInUser);
  }

  @override
  Future<void> signInWithRedirect(AuthProvider provider) async {
    redirectCalls++;
  }

  @override
  Future<UserCredential> getRedirectResult() async {
    return _FakeUserCredential(redirectUser);
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    signedInUser = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogleAccount implements GoogleSignInAccount {
  @override
  final String id;
  @override
  final String email;
  @override
  String? get displayName => null;
  @override
  String? get photoUrl => null;

  _FakeGoogleAccount({
    required this.id,
    required this.email,
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogleSignIn implements GoogleSignIn {
  GoogleSignInAccount? account;
  Object? throwOnSignIn;

  @override
  Future<GoogleSignInAccount?> signIn() async {
    if (throwOnSignIn != null) throw throwOnSignIn!;
    return account;
  }

  @override
  Future<GoogleSignInAccount?> signOut() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AuthService Web & Firestore authorization', () {
    test('bootstraps primary admin gurugokul227@gmail.com when missing in Admin collection', () async {
      final db = _InMemoryFirestore();
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'uid_guru_1',
          email: 'GuruGokul227@gmail.com',
          displayName: 'Guru Gokul Reddy R',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final admin = await service.signInWithGoogle();

      expect(admin, isNotNull);
      expect(admin!.uid, 'uid_guru_1');
      expect(admin.email, 'gurugokul227@gmail.com');
      expect(admin.role, 'Admin');
      expect(db.store['Admin']!['uid_guru_1']?['email'], 'gurugokul227@gmail.com');
      expect(auth.signOutCount, 0);
    });

    test('authenticates primary admin even when Admin collection listing is denied by rules', () async {
      final db = _InMemoryFirestore()
        ..failAdminEmailQuery = true
        ..failAdminCollectionGet = true
        ..failSubAdminGet = true;
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'uid_guru_2',
          email: 'gurugokul227@gmail.com',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final admin = await service.signInWithGoogle();

      expect(admin, isNotNull);
      expect(admin!.uid, 'uid_guru_2');
      expect(admin.email, 'gurugokul227@gmail.com');
      expect(auth.signOutCount, 0);
    });

    test('succeeds for existing admin with custom doc ID and mixed-case email even if update fails', () async {
      final db = _InMemoryFirestore()..failAdminDocUpdate = true;
      db.store['Admin']!['legacy_doc'] = {
        'email': '  GuruGokul227@GMAIL.com ',
        'displayName': 'Guru Gokul',
        'role': 'Admin',
        'branch': 'BTC',
      };
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'different_auth_uid',
          email: 'gurugokul227@gmail.com',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final admin = await service.signInWithGoogle();

      expect(admin, isNotNull);
      expect(admin!.uid, 'legacy_doc');
      expect(admin.displayName, 'Guru Gokul');
      expect(auth.signOutCount, 0);
    });

    test('succeeds for registered Sub Admin on Web', () async {
      final db = _InMemoryFirestore();
      db.store['Sub Admin']!['sub_1'] = {
        'name': 'Faculty Coordinator',
        'email': 'coord@nttf.co.in',
        'branch': 'BTC',
      };
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'fb_sub_uid',
          email: 'coord@nttf.co.in',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final admin = await service.signInWithGoogle();

      expect(admin, isNotNull);
      expect(admin!.role, 'Sub Admin');
      expect(admin.email, 'coord@nttf.co.in');
    });

    test('denies unauthorized Google account and signs out on Web', () async {
      final db = _InMemoryFirestore();
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'student_uid',
          email: 'student@gmail.com',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      await expectLater(
        service.signInWithGoogle(),
        throwsA(
          isA<FirebaseAuthException>()
              .having((e) => e.code, 'code', 'permission-denied')
              .having((e) => e.message, 'message', contains('student@gmail.com')),
        ),
      );
      expect(auth.signOutCount, 1);
    });

    test('surfaces Firestore permission error when even primary admin write is denied', () async {
      final db = _InMemoryFirestore()
        ..failAdminCollectionGet = true
        ..failAdminEmailQuery = true
        ..failSubAdminGet = true
        ..failAdminDocSet = true;
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'uid_guru_3',
          email: 'gurugokul227@gmail.com',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      await expectLater(
        service.signInWithGoogle(),
        throwsA(
          isA<FirebaseAuthException>()
              .having((e) => e.code, 'code', 'permission-denied')
              .having((e) => e.message, 'message', contains('Firestore')),
        ),
      );
      expect(auth.signOutCount, 1);
    });

    test('does not bypass access control on Android when unauthorized Google account signs in', () async {
      final db = _InMemoryFirestore();
      db.store['Admin']!['primary'] = {
        'email': 'gurugokul227@gmail.com',
        'displayName': 'Guru Gokul',
        'role': 'Admin',
      };
      final google = _FakeGoogleSignIn()
        ..account = _FakeGoogleAccount(id: 'g_1', email: 'intruder@gmail.com');
      final service = AuthService(
        auth: _FakeFirebaseAuth(),
        firestore: db,
        googleSignIn: google,
        isWeb: false,
      );

      await expectLater(
        service.signInWithGoogle(),
        throwsA(
          isA<FirebaseAuthException>().having((e) => e.code, 'code', 'permission-denied'),
        ),
      );
    });

    test('keeps Android PlatformException SHA-1 fallback to primary admin', () async {
      final db = _InMemoryFirestore();
      db.store['Admin']!['other'] = {
        'email': 'other@nttf.co.in',
        'displayName': 'Other Admin',
      };
      db.store['Admin']!['primary'] = {
        'email': 'gurugokul227@gmail.com',
        'displayName': 'Guru Gokul Reddy R',
      };
      final google = _FakeGoogleSignIn()
        ..throwOnSignIn = PlatformException(code: 'sign_in_failed', message: '10');
      final service = AuthService(
        auth: _FakeFirebaseAuth(),
        firestore: db,
        googleSignIn: google,
        isWeb: false,
      );

      final admin = await service.signInWithGoogle();

      expect(admin, isNotNull);
      expect(admin!.email, 'gurugokul227@gmail.com');
    });

    test('getAdminProfile resolves custom Admin doc via case-insensitive email', () async {
      final db = _InMemoryFirestore();
      db.store['Admin']!['custom_id'] = {
        'email': 'GuruGokul227@gmail.com',
        'displayName': 'Guru Gokul Reddy R',
      };
      final auth = _FakeFirebaseAuth()
        ..signedInUser = _FakeUser(
          uid: 'fb_uid_99',
          email: 'gurugokul227@gmail.com',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final profile = await service.getAdminProfile('fb_uid_99');

      expect(profile, isNotNull);
      expect(profile!.uid, 'custom_id');
    });

    test('falls back to signInWithRedirect when PWA popup is blocked', () async {
      final db = _InMemoryFirestore();
      final auth = _FakeFirebaseAuth()
        ..popupException = FirebaseAuthException(code: 'popup-blocked');
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final result = await service.signInWithGoogle();

      expect(result, isNull);
      expect(auth.redirectCalls, 1);
    });

    test('completeWebRedirectSignIn authorizes and provisions primary admin after PWA redirect', () async {
      final db = _InMemoryFirestore();
      final auth = _FakeFirebaseAuth()
        ..redirectUser = _FakeUser(
          uid: 'redirect_uid_1',
          email: 'gurugokul227@gmail.com',
          displayName: 'Guru Gokul Reddy R',
        );
      final service = AuthService(auth: auth, firestore: db, isWeb: true);

      final admin = await service.completeWebRedirectSignIn();

      expect(admin, isNotNull);
      expect(admin!.uid, 'redirect_uid_1');
      expect(admin.loginMethod, 'google_web_redirect');
      expect(db.store['Admin']!['redirect_uid_1']?['email'], 'gurugokul227@gmail.com');
    });
  });
}
