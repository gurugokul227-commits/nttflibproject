import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/story_comic_book.dart';
import '../models/notification_item.dart';
import '../services/firestore_service.dart';
import '../services/supabase_service.dart';

class StoryComicProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final SupabaseService _supabaseService = SupabaseService();

  List<StoryComicBook> _allStories = [];
  String _searchQuery = '';
  String _selectedCategory = 'All'; // 'All', 'Story Book', 'Comic Book'
  bool _isLoading = false;
  bool _isUploading = false;

  StreamSubscription? _subscription;

  List<StoryComicBook> get stories {
    return _allStories.where((s) {
      final matchesSearch = s.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCat = _selectedCategory == 'All' || s.category.toLowerCase() == _selectedCategory.toLowerCase();
      return matchesSearch && matchesCat;
    }).toList();
  }

  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  StoryComicProvider() {
    initStream();
  }

  void initStream({String branch = 'BTC'}) {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _firestoreService.streamStoryComicBooks(branch: branch).listen((list) {
      _allStories = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Future<void> addStoryComic({
    required String title,
    required String category,
    required String coverImageBase64,
    required Uint8List pdfBytes,
    required String fileName,
    String branch = 'BTC',
    String adminName = 'Admin',
  }) async {
    _isUploading = true;
    notifyListeners();

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storagePath = 'Story_Comic_Books/${branch}_${timestamp}_$fileName';

      final publicUrl = await _supabaseService.uploadFileBytes(
        storagePath: storagePath,
        bytes: pdfBytes,
        mimeType: 'application/pdf',
      );

      final newBook = StoryComicBook(
        id: '',
        title: title.trim(),
        category: category,
        coverImageBase64: coverImageBase64,
        pdfUrl: publicUrl ?? '',
        storagePath: storagePath,
        fileName: fileName,
        branch: branch,
        createdAt: DateTime.now().toIso8601String(),
      );

      await _firestoreService.addStoryComicBook(newBook);

      await _firestoreService.createNotification(NotificationItem(
        id: '',
        title: 'Story Book Added',
        message: '$category "$title" was uploaded by $adminName.',
        type: 'add_story',
        icon: 'book-open',
        color: '#FF8500',
        actorName: adminName,
        targetTitle: title,
        branch: branch,
        timestamp: DateTime.now().toIso8601String(),
      ));
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }

  Future<void> deleteStoryComic(StoryComicBook story, {String adminName = 'Admin'}) async {
    await _firestoreService.deleteStoryComicBook(story.id);

    if (story.storagePath.isNotEmpty) {
      await _supabaseService.deleteFile(story.storagePath);
    }

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Story Book Deleted',
      message: '${story.category} "${story.title}" was deleted by $adminName.',
      type: 'delete_story',
      icon: 'trash',
      color: '#EE5D50',
      actorName: adminName,
      targetTitle: story.title,
      branch: story.branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
