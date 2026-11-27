import 'dart:async';
import 'package:flutter/material.dart';
import '../models/admin_user.dart';
import '../models/sub_admin_user.dart';
import '../models/student_user.dart';
import '../models/notification_item.dart';
import '../services/firestore_service.dart';

class UsersProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  int _selectedTabIndex = 0; // 0: Users, 1: Sub Admin, 2: Admin
  String _searchQuery = '';
  String _courseFilter = 'All'; // 'All', 'CP08', 'CP01', 'CP15'
  bool _isLoading = false;

  List<AdminUser> _admins = [];
  List<SubAdminUser> _subAdmins = [];
  List<StudentUser> _students = [];

  StreamSubscription? _subAdminsSub;
  StreamSubscription? _subSubsSub;
  StreamSubscription? _subStudentsSub;

  int get selectedTabIndex => _selectedTabIndex;
  String get searchQuery => _searchQuery;
  String get courseFilter => _courseFilter;
  bool get isLoading => _isLoading;

  List<AdminUser> get admins {
    if (_searchQuery.isEmpty) return _admins;
    return _admins.where((a) =>
      a.displayName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
      a.email.toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  List<SubAdminUser> get subAdmins {
    return _subAdmins.where((s) {
      final matchesSearch = _searchQuery.isEmpty ||
          s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.course.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCourse = _courseFilter == 'All' || s.courseCode.toUpperCase() == _courseFilter.toUpperCase();
      return matchesSearch && matchesCourse;
    }).toList();
  }

  List<StudentUser> get students {
    return _students.where((u) {
      final matchesSearch = _searchQuery.isEmpty ||
          u.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.btcId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.course.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCourse = _courseFilter == 'All' || u.courseCode.toUpperCase() == _courseFilter.toUpperCase();
      return matchesSearch && matchesCourse;
    }).toList();
  }

  UsersProvider() {
    initStreams();
  }

  void initStreams({String branch = 'BTC'}) {
    _subAdminsSub?.cancel();
    _subSubsSub?.cancel();
    _subStudentsSub?.cancel();
    _isLoading = true;
    notifyListeners();

    _subAdminsSub = _firestoreService.streamAdmins(branch: branch).listen((list) {
      _admins = list;
      _isLoading = false;
      notifyListeners();
    });

    _subSubsSub = _firestoreService.streamSubAdmins(branch: branch).listen((list) {
      _subAdmins = list;
      _isLoading = false;
      notifyListeners();
    });

    _subStudentsSub = _firestoreService.streamStudents(branch: branch).listen((list) {
      _students = list;
      _isLoading = false;
      notifyListeners();
    });
  }

  void setTabIndex(int index) {
    _selectedTabIndex = index;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCourseFilter(String course) {
    _courseFilter = course;
    notifyListeners();
  }

  Future<void> addSubAdmin({
    required String name,
    required String email,
    required String password,
    required String course,
    String branch = 'BTC',
    String adminName = 'Admin',
  }) async {
    final courseCode = course.contains('-') ? course.split('-')[0].trim() : course.trim();
    final newSub = SubAdminUser(
      id: '',
      name: name.trim(),
      username: email.split('@')[0],
      email: email.trim().toLowerCase(),
      password: password.trim(),
      course: course.trim(),
      courseCode: courseCode,
      branch: branch,
      addedBy: adminName,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _firestoreService.addSubAdmin(newSub);

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Sub Admin Added',
      message: 'Sub Admin "$name" ($courseCode) was registered by $adminName.',
      type: 'add_subadmin',
      icon: 'user-shield',
      color: '#3B82F6',
      actorName: adminName,
      targetTitle: name,
      branch: branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  Future<void> updateSubAdmin({
    required String id,
    required String name,
    required String username,
    required String email,
    required String password,
    required String course,
    String branch = 'BTC',
    String adminName = 'Admin',
  }) async {
    final courseCode = course.contains('-') ? course.split('-')[0].trim() : course.trim();
    await _firestoreService.updateSubAdmin(id, {
      'name': name.trim(),
      'username': username.trim().isNotEmpty ? username.trim() : email.split('@')[0],
      'email': email.trim().toLowerCase(),
      'password': password.trim(),
      'course': course.trim(),
      'courseCode': courseCode,
      'updatedAt': DateTime.now().toIso8601String(),
    });

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Sub Admin Updated',
      message: 'Sub Admin "$name" ($courseCode) was updated by $adminName.',
      type: 'update_subadmin',
      icon: 'user-edit',
      color: '#2563EB',
      actorName: adminName,
      targetTitle: name,
      branch: branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  Future<void> deleteSubAdmin(SubAdminUser sub, {String adminName = 'Admin'}) async {
    await _firestoreService.deleteSubAdmin(sub.id);

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Sub Admin Removed',
      message: 'Sub Admin "${sub.name}" was deleted by $adminName.',
      type: 'delete_subadmin',
      icon: 'trash',
      color: '#EE5D50',
      actorName: adminName,
      targetTitle: sub.name,
      branch: sub.branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  Future<void> addStudent({
    required String name,
    required String btcId,
    required String email,
    required String password,
    required String course,
    String? subAdminId,
    String? subAdminName,
    String branch = 'BTC',
    String adminName = 'Admin',
  }) async {
    final courseCode = course.contains('-') ? course.split('-')[0].trim() : course.trim();
    final newStudent = StudentUser(
      id: '',
      name: name.trim(),
      btcId: btcId.trim(),
      username: btcId.trim(),
      email: email.trim().toLowerCase(),
      password: password.trim(),
      course: course.trim(),
      courseCode: courseCode,
      branch: branch,
      subAdminId: subAdminId ?? '',
      subAdminName: subAdminName ?? 'Sub Admin',
      addedBy: adminName,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _firestoreService.addStudent(newStudent);

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'User Added',
      message: 'Student "$name" ($btcId) was registered into $courseCode.',
      type: 'add_user',
      icon: 'user-plus',
      color: '#10B981',
      actorName: adminName,
      targetTitle: name,
      branch: branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  Future<void> deleteStudent(StudentUser student, {String adminName = 'Admin'}) async {
    await _firestoreService.deleteStudent(student.id);

    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'User Removed',
      message: 'Student "${student.name}" (${student.btcId}) was deleted by $adminName.',
      type: 'delete_user',
      icon: 'trash',
      color: '#EE5D50',
      actorName: adminName,
      targetTitle: student.name,
      branch: student.branch,
      timestamp: DateTime.now().toIso8601String(),
    ));
  }

  @override
  void dispose() {
    _subAdminsSub?.cancel();
    _subSubsSub?.cancel();
    _subStudentsSub?.cancel();
    super.dispose();
  }
}
