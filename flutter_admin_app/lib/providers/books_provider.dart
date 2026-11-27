import 'dart:async';
import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/notification_item.dart';
import '../services/firestore_service.dart';

class BooksProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<Book> _allBooks = [];
  String _searchQuery = '';
  String _selectedStatus = 'All';
  bool _isLoading = false;

  StreamSubscription? _subscription;

  List<Book> get books {
    return _allBooks.where((b) {
      final matchesSearch = b.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          b.author.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus = _selectedStatus == 'All' || b.status.toLowerCase() == _selectedStatus.toLowerCase();
      return matchesSearch && matchesStatus;
    }).toList();
  }

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedStatus => _selectedStatus;

  BooksProvider() {
    initStream();
  }

  void initStream({String branch = 'BTC'}) {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _firestoreService.streamBooks(branch: branch).listen((list) {
      _allBooks = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _selectedStatus = status;
    notifyListeners();
  }

  Future<void> addBook({
    required String title,
    required String author,
    required String description,
    required int quantity,
    required String coverImageBase64,
    String branch = 'BTC',
    String adminName = 'Admin',
  }) async {
    final newBook = Book(
      id: '',
      title: title.trim(),
      author: author.trim(),
      description: description.trim(),
      qty: quantity,
      status: quantity > 0 ? 'Available' : 'Issued',
      coverImageBase64: coverImageBase64,
      branch: branch,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _firestoreService.addBook(newBook);

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Book Added',
      message: 'Book "$title" by $author ($quantity copies) added by $adminName.',
      type: 'add_book',
      icon: 'book',
      color: '#216FE8',
      actorName: adminName,
      targetTitle: title,
      branch: branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  Future<void> updateBook(Book book) async {
    await _firestoreService.updateBook(book);
  }

  Future<void> deleteBook(String id, String title, {String branch = 'BTC', String adminName = 'Admin'}) async {
    await _firestoreService.deleteBook(id);

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Book Deleted',
      message: 'Book "$title" was removed from catalog by $adminName.',
      type: 'delete_book',
      icon: 'trash',
      color: '#EE5D50',
      actorName: adminName,
      targetTitle: title,
      branch: branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
