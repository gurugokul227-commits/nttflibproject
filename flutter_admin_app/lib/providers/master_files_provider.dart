import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/master_file.dart';
import '../models/notification_item.dart';
import '../services/firestore_service.dart';
import '../services/supabase_service.dart';

class MasterFilesProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final SupabaseService _supabaseService = SupabaseService();

  List<MasterFile> _allFiles = [];
  String _activeCourse = 'CP08'; // 'CP08', 'CP01', 'CP15'
  int _activeYear = 1; // 1, 2, 3
  int _activeSemester = 1; // 1 to 6
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isUploading = false;

  StreamSubscription? _subscription;

  List<MasterFile> get files {
    return _allFiles.where((f) {
      final matchesCourse = f.course.toUpperCase() == _activeCourse.toUpperCase();
      final matchesYear = f.yearNum == _activeYear;
      final matchesSem = f.semesterNum == _activeSemester;
      final matchesSearch = _searchQuery.isEmpty || f.fileName.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCourse && matchesYear && matchesSem && matchesSearch;
    }).toList();
  }

  // Count files per course
  int countForCourse(String course) {
    return _allFiles.where((f) => f.course.toUpperCase() == course.toUpperCase()).length;
  }

  // Count files for specific year & semester in active course
  int countForSem(int year, int sem) {
    return _allFiles.where((f) =>
      f.course.toUpperCase() == _activeCourse.toUpperCase() &&
      f.yearNum == year &&
      f.semesterNum == sem
    ).length;
  }

  String get activeCourse => _activeCourse;
  int get activeYear => _activeYear;
  int get activeSemester => _activeSemester;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;

  MasterFilesProvider() {
    initStream();
  }

  void initStream({String branch = 'BTC'}) {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _firestoreService.streamCourseMaterials(branch: branch).listen((list) {
      _allFiles = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  void setCourse(String course) {
    _activeCourse = course;
    // Reset to year 1 and sem 1
    _activeYear = 1;
    _activeSemester = 1;
    notifyListeners();
  }

  void setYearAndSemester(int year, int semester) {
    _activeYear = year;
    _activeSemester = semester;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> uploadMaterial({
    required String fileName,
    required Uint8List fileBytes,
    required String mimeType,
    required int year,
    required int semester,
    String branch = 'BTC',
    String adminName = 'Admin',
    String adminEmail = '',
  }) async {
    _isUploading = true;
    notifyListeners();

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final storagePath = 'Master_Files/$branch/$_activeCourse/Year${year}_Sem$semester/${timestamp}_$fileName';

      final publicUrl = await _supabaseService.uploadFileBytes(
        storagePath: storagePath,
        bytes: fileBytes,
        mimeType: mimeType,
      );

      final newMaterial = MasterFile(
        id: '',
        course: _activeCourse,
        year: year,
        semester: semester,
        fileName: fileName,
        fileUrl: publicUrl ?? '',
        storagePath: storagePath,
        branch: branch,
        uploadedAt: DateTime.now().toIso8601String(),
        uploadedBy: adminEmail,
      );

      await _firestoreService.addCourseMaterial(newMaterial);

      await _firestoreService.createNotification(NotificationItem(
        id: '',
        title: 'Master File Uploaded',
        message: 'Material "$fileName" for $_activeCourse (Year $year, Sem $semester) was uploaded by $adminName.',
        type: 'add_material',
        icon: 'file-upload',
        color: '#F59E0B',
        actorName: adminName,
        targetTitle: fileName,
        branch: branch,
        timestamp: DateTime.now().toIso8601String(),
      ));
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }

  Future<void> deleteMaterial(MasterFile material, {String adminName = 'Admin'}) async {
    await _firestoreService.deleteCourseMaterial(material.id);

    if (material.storagePath.isNotEmpty) {
      await _supabaseService.deleteFile(material.storagePath);
    }

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Master File Deleted',
      message: 'File "${material.fileName}" was removed from ${material.course} by $adminName.',
      type: 'delete_material',
      icon: 'trash',
      color: '#EE5D50',
      actorName: adminName,
      targetTitle: material.fileName,
      branch: material.branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
