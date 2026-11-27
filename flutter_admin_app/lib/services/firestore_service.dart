import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/book.dart';
import '../models/story_comic_book.dart';
import '../models/master_file.dart';
import '../models/admin_user.dart';
import '../models/sub_admin_user.dart';
import '../models/student_user.dart';
import '../models/ledger_item.dart';
import '../models/notification_item.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static bool matchesBranch(String itemBranch, String? currentBranch) {
    if (currentBranch == null || currentBranch.isEmpty || currentBranch.toUpperCase() == 'ALL') {
      return true;
    }
    if (itemBranch.isEmpty || itemBranch.toUpperCase() == 'ALL') {
      return true;
    }
    return itemBranch.toUpperCase() == currentBranch.toUpperCase();
  }

  // ========================================================
  // BOOKS
  // ========================================================
  Stream<List<Book>> streamBooks({String? branch}) {
    return _db.collection('books').snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => Book.fromFirestore(doc.data(), doc.id)).where((book) {
        return matchesBranch(book.branch, branch);
      }).toList();
      return list;
    });
  }

  Future<void> addBook(Book book) async {
    await _db.collection('books').add(book.toMap());
  }

  Future<void> updateBook(Book book) async {
    await _db.collection('books').doc(book.id).update(book.toMap());
  }

  Future<void> deleteBook(String id) async {
    await _db.collection('books').doc(id).delete();
  }

  // ========================================================
  // STORY & COMIC BOOKS
  // ========================================================
  Stream<List<StoryComicBook>> streamStoryComicBooks({String? branch}) {
    return _db.collection('Story_Comic_Books').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => StoryComicBook.fromFirestore(doc.data(), doc.id)).where((story) {
        return matchesBranch(story.branch, branch);
      }).toList();
    });
  }

  Future<void> addStoryComicBook(StoryComicBook story) async {
    await _db.collection('Story_Comic_Books').add(story.toMap());
  }

  Future<void> deleteStoryComicBook(String id) async {
    await _db.collection('Story_Comic_Books').doc(id).delete();
  }

  // ========================================================
  // COURSE MATERIALS (MASTER FILES)
  // ========================================================
  Stream<List<MasterFile>> streamCourseMaterials({String? course, String? branch}) {
    return _db.collection('course_materials').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => MasterFile.fromFirestore(doc.data(), doc.id)).where((file) {
        if (course != null && course.isNotEmpty && file.course.toUpperCase() != course.toUpperCase()) {
          return false;
        }
        return matchesBranch(file.branch, branch);
      }).toList();
    });
  }

  Future<void> addCourseMaterial(MasterFile file) async {
    await _db.collection('course_materials').add(file.toMap());
  }

  Future<void> deleteCourseMaterial(String id) async {
    await _db.collection('course_materials').doc(id).delete();
  }

  // ========================================================
  // ADMIN DIRECTORY
  // ========================================================
  Stream<List<AdminUser>> streamAdmins({String? branch}) {
    return _db.collection('Admin').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => AdminUser.fromFirestore(doc.data(), doc.id)).where((admin) {
        return matchesBranch(admin.branch, branch);
      }).toList();
    });
  }

  // ========================================================
  // SUB ADMIN DIRECTORY
  // ========================================================
  Stream<List<SubAdminUser>> streamSubAdmins({String? branch}) {
    return _db.collection('Sub Admin').snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => SubAdminUser.fromFirestore(doc.data(), doc.id)).where((sub) {
        return matchesBranch(sub.branch, branch);
      }).toList();

      const orderMap = {'CP08': 1, 'CP01': 2, 'CP15': 3};
      list.sort((a, b) {
        final ordA = orderMap[a.courseCode.toUpperCase()] ?? 99;
        final ordB = orderMap[b.courseCode.toUpperCase()] ?? 99;
        if (ordA != ordB) return ordA.compareTo(ordB);
        return a.name.compareTo(b.name);
      });
      return list;
    });
  }

  Future<void> addSubAdmin(SubAdminUser subAdmin) async {
    await _db.collection('Sub Admin').add(subAdmin.toMap());
  }

  Future<void> updateSubAdmin(String id, Map<String, dynamic> data) async {
    await _db.collection('Sub Admin').doc(id).update(data);
  }

  Future<void> deleteSubAdmin(String id) async {
    await _db.collection('Sub Admin').doc(id).delete();
  }

  // ========================================================
  // USER / STUDENT DIRECTORY
  // ========================================================
  Stream<List<StudentUser>> streamStudents({String? branch, String? subAdminId}) {
    return _db.collection('users').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => StudentUser.fromFirestore(doc.data(), doc.id)).where((user) {
        if (subAdminId != null && subAdminId.isNotEmpty && user.subAdminId != subAdminId) {
          return false;
        }
        return matchesBranch(user.branch, branch);
      }).toList();
    });
  }

  Future<void> addStudent(StudentUser student) async {
    await _db.collection('users').add(student.toMap());
  }

  Future<void> deleteStudent(String id) async {
    await _db.collection('users').doc(id).delete();
  }

  // ========================================================
  // LEDGER (ISSUED, DUE, OVERDUE)
  // ========================================================
  Stream<List<LedgerItem>> streamLedger({String? branch}) {
    return _db.collection('ledger').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => LedgerItem.fromFirestore(doc.data(), doc.id)).where((item) {
        return matchesBranch(item.branch, branch);
      }).toList();
    });
  }

  // ========================================================
  // BOOK REQUESTS
  // ========================================================
  Stream<List<Map<String, dynamic>>> streamBookRequests({String? branch}) {
    return _db.collection('book_requests').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).where((req) {
        final reqBranch = (req['branch'] ?? '').toString();
        return matchesBranch(reqBranch, branch);
      }).toList();
    });
  }

  // ========================================================
  // NOTIFICATIONS
  // ========================================================
  Stream<List<NotificationItem>> streamNotifications({String? branch}) {
    return _db.collection('notifications').snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => NotificationItem.fromFirestore(doc.data(), doc.id)).where((notif) {
        return matchesBranch(notif.branch, branch);
      }).toList();
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await _db.collection('notifications').doc(id).update({'isRead': true});
    } catch (e) {
      if (kDebugMode) {
        print('[FirestoreService] markNotificationRead error: $e');
      }
    }
  }

  Future<void> markAllNotificationsRead() async {
    try {
      final snap = await _db.collection('notifications').where('isRead', isEqualTo: false).get();
      for (final doc in snap.docs) {
        await doc.reference.update({'isRead': true});
      }
    } catch (e) {
      if (kDebugMode) {
        print('[FirestoreService] markAllNotificationsRead error: $e');
      }
    }
  }

  Future<void> clearAllNotifications({String? branch}) async {
    try {
      final snap = await _db.collection('notifications').get();
      for (final doc in snap.docs) {
        final data = doc.data();
        if (branch == null || branch.isEmpty || data['branch'] == null || data['branch'] == branch || data['branch'] == 'All') {
          await doc.reference.delete();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('[FirestoreService] clearAllNotifications error: $e');
      }
    }
  }

  Future<void> createNotification(NotificationItem notification) async {
    try {
      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      if (kDebugMode) {
        print('[FirestoreService] createNotification error: $e');
      }
    }
  }
}
