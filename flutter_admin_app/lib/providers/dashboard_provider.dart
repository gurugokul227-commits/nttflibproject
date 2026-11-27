import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/story_comic_book.dart';
import '../models/notification_item.dart';
import '../models/ledger_item.dart';
import '../services/firestore_service.dart';

class DashboardProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  int totalBooks = 0;
  int totalStoryComics = 0;
  int totalMasterFiles = 0;
  int totalMembers = 0; // All types: Admin (3) + Subadmin (1) + Regular Users (4) = 8
  int totalSubAdmins = 0; // Sub Admins only (1)
  int totalRegularUsers = 0; // Regular Users / Students only (4)
  int totalAdmins = 0; // Admins only (3)
  int totalIssued = 0; // Only issued / accepted books count in books collection (3)
  int totalDue = 0;
  int totalOverdue = 0;
  int totalBookRequests = 0;
  int unreadNotificationsCount = 0;

  List<NotificationItem> recentActivities = [];
  List<Book> recentBooks = [];
  List<StoryComicBook> highlightStories = [];

  // Live top 2 preview items for dashboard
  List<Map<String, dynamic>> dueBooksPreview = [];
  List<Map<String, dynamic>> bookRequestsPreview = [];

  // Raw cached collections for cross-referencing
  List<Book> _rawBooks = [];
  List<StoryComicBook> _rawStories = [];
  List<LedgerItem> _rawLedger = [];
  List<Map<String, dynamic>> _rawRequests = [];

  StreamSubscription? _subBooks;
  StreamSubscription? _subStories;
  StreamSubscription? _subFiles;
  StreamSubscription? _subUsers;
  StreamSubscription? _subSubs;
  StreamSubscription? _subAdmins;
  StreamSubscription? _subLedger;
  StreamSubscription? _subRequests;
  StreamSubscription? _subNotifications;

  DashboardProvider() {
    initRealtimeStreams();
  }

  void initRealtimeStreams({String branch = 'BTC'}) {
    _subBooks?.cancel();
    _subStories?.cancel();
    _subFiles?.cancel();
    _subUsers?.cancel();
    _subSubs?.cancel();
    _subAdmins?.cancel();
    _subLedger?.cancel();
    _subRequests?.cancel();
    _subNotifications?.cancel();

    _subBooks = _firestoreService.streamBooks(branch: branch).listen((books) {
      _rawBooks = books;
      recentBooks = books.take(5).toList();
      _recalculateStats();
    });

    _subStories = _firestoreService.streamStoryComicBooks(branch: branch).listen((stories) {
      _rawStories = stories;
      totalStoryComics = stories.length;
      highlightStories = stories.take(4).toList();
      _recalculateStats();
    });

    _subFiles = _firestoreService.streamCourseMaterials(branch: branch).listen((files) {
      totalMasterFiles = files.length;
      notifyListeners();
    });

    _subUsers = _firestoreService.streamStudents(branch: branch).listen((users) {
      totalRegularUsers = users.length;
      _recalculateUserStats();
    });

    _subSubs = _firestoreService.streamSubAdmins(branch: branch).listen((subs) {
      totalSubAdmins = subs.length;
      _recalculateUserStats();
    });

    _subAdmins = _firestoreService.streamAdmins(branch: branch).listen((admins) {
      totalAdmins = admins.length;
      _recalculateUserStats();
    });

    _subLedger = _firestoreService.streamLedger(branch: branch).listen((items) {
      _rawLedger = items;
      _recalculateStats();
    });

    _subRequests = _firestoreService.streamBookRequests(branch: branch).listen((reqs) {
      _rawRequests = reqs;
      _recalculateStats();
    });

    _subNotifications = _firestoreService.streamNotifications(branch: branch).listen((notifs) {
      recentActivities = notifs.take(8).toList();
      unreadNotificationsCount = notifs.where((n) => !n.isRead).length;
      notifyListeners();
    });
  }

  void _recalculateUserStats() {
    // Exact Web application formula:
    // uiTotalMembers = mappedAdmins.length + subAdminsList.length + regularUsersList.length;
    totalMembers = totalAdmins + totalSubAdmins + totalRegularUsers;
    notifyListeners();
  }

  DateTime? _parseSafeDueDate(dynamic val) {
    if (val == null) return null;
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    final s = val.toString().trim();
    if (s.isEmpty) return null;
    final dmy = RegExp(r'^(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{4})$').firstMatch(s);
    if (dmy != null) {
      return DateTime(int.parse(dmy.group(3)!), int.parse(dmy.group(2)!), int.parse(dmy.group(1)!));
    }
    return DateTime.tryParse(s);
  }

  void _recalculateStats() {
    // 1. TOTAL BOOKS: sum of qty across books + count of story/comic books (matches Web grandTotalBooks: 310)
    final regularBooksTotal = _rawBooks.fold(0, (sum, b) => sum + b.quantity);
    totalBooks = regularBooksTotal + _rawStories.length;

    // 2. ISSUED BOOKS: in books catalog, count of books with status == 'issued' / 'accepted' / 'approved' (matches Web: 3)
    totalIssued = _rawBooks.where((b) {
      final s = b.status.toLowerCase().trim();
      return s == 'issued' || s == 'accepted' || s == 'approved';
    }).fold(0, (sum, b) => sum + b.quantity);

    // Map for fast cover and author lookup by lowercase clean title
    final bookMetaMap = <String, Map<String, String>>{};
    for (final b in _rawBooks) {
      if (b.title.isNotEmpty) {
        bookMetaMap[b.title.trim().toLowerCase()] = {
          'cover': b.coverImageBase64,
          'author': b.author,
        };
      }
    }
    for (final s in _rawStories) {
      if (s.title.isNotEmpty) {
        bookMetaMap[s.title.trim().toLowerCase()] = {
          'cover': s.coverImageBase64,
          'author': s.category,
        };
      }
    }

    // 3. DUE BOOKS CALCULATION (Matching Web getAllDueBooksData())
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final List<Map<String, dynamic>> allDueList = [];
    int dueSoonCount = 0;
    int overdueCount = 0;

    for (final item in _rawLedger) {
      final status = item.status.toLowerCase().trim();
      if (status == 'returned' || status == 'completed' || status == 'cancelled') continue;

      DateTime? due = _parseSafeDueDate(item.dueDate);
      if (due == null && item.issuedOn.isNotEmpty) {
        final issued = _parseSafeDueDate(item.issuedOn);
        if (issued != null) {
          due = issued.add(const Duration(days: 14));
        }
      }
      if (due == null) continue;

      final dueDay = DateTime(due.year, due.month, due.day);
      final diffDays = dueDay.difference(today).inDays;

      if (diffDays < 0) {
        overdueCount++;
      } else if (diffDays <= 7) {
        dueSoonCount++;
      }

      final title = item.title.isNotEmpty ? item.title : 'Library Book';
      final meta = bookMetaMap[title.toLowerCase().trim()] ?? {};
      final cover = item.coverImageBase64.isNotEmpty
          ? item.coverImageBase64
          : (meta['cover'] ?? '');
      final author = meta['author'] ?? item.author;

      allDueList.add({
        'id': item.id,
        'title': title,
        'author': author.isNotEmpty ? author : 'Author N/A',
        'borrower': item.userName.isNotEmpty ? item.userName : 'Member',
        'btcId': item.btcId,
        'dueDate': item.dueDate.isNotEmpty ? item.dueDate : '${due.year}-${due.month.toString().padLeft(2, '0')}-${due.day.toString().padLeft(2, '0')}',
        'daysLeft': diffDays,
        'cover': cover,
      });
    }

    // Sort ascending by urgency (fewest days left to more)
    allDueList.sort((a, b) => (a['daysLeft'] as int).compareTo(b['daysLeft'] as int));

    totalDue = dueSoonCount;
    totalOverdue = overdueCount;

    // Strictly Due Soon books only (diffDays >= 0). NEVER show overdue books!
    final dueSoonList = allDueList.where((b) => (b['daysLeft'] as int) >= 0).toList();
    dueSoonList.sort((a, b) => (a['daysLeft'] as int).compareTo(b['daysLeft'] as int));

    // Exactly 2 books for Dashboard Preview (due soon only)
    dueBooksPreview = dueSoonList.take(2).toList();

    // 4. BOOK REQUESTS CALCULATION (Matching Web renderBookRequestsUI())
    final pendingRequests = _rawRequests.where((r) {
      final s = (r['status'] ?? 'pending').toString().toLowerCase().trim();
      return s == 'pending';
    }).toList();

    totalBookRequests = pendingRequests.length;

    final List<Map<String, dynamic>> processedRequests = [];
    for (final req in pendingRequests) {
      final title = (req['bookTitle'] ?? req['title'] ?? req['bookName'] ?? 'Library Book').toString().trim();
      final meta = bookMetaMap[title.toLowerCase()] ?? {};
      final rawCover = (req['bookCover'] ?? req['coverImageBase64'] ?? req['cover'] ?? req['imageUrl'] ?? '').toString().trim();
      final cover = rawCover.isNotEmpty ? rawCover : (meta['cover'] ?? '');

      processedRequests.add({
        'id': req['id'] ?? '',
        'title': title.isNotEmpty ? title : 'Library Book',
        'studentName': (req['userName'] ?? req['studentName'] ?? req['name'] ?? req['user'] ?? 'Student').toString(),
        'btcId': (req['btcId'] ?? req['btci'] ?? req['contactInfo'] ?? '').toString(),
        'dueDate': (req['dueDate'] ?? '').toString(),
        'requestedAt': (req['requestedAt'] ?? req['createdAt'] ?? '').toString(),
        'cover': cover,
        'bookId': (req['bookId'] ?? '').toString(),
      });
    }

    // Exactly 2 requests for Dashboard Preview
    bookRequestsPreview = processedRequests.take(2).toList();

    notifyListeners();
  }

  @override
  void dispose() {
    _subBooks?.cancel();
    _subStories?.cancel();
    _subFiles?.cancel();
    _subUsers?.cancel();
    _subSubs?.cancel();
    _subAdmins?.cancel();
    _subLedger?.cancel();
    _subRequests?.cancel();
    _subNotifications?.cancel();
    super.dispose();
  }
}
