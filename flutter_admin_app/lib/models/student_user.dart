class StudentUser {
  final String id;
  final String name;
  final String btcId;
  final String username;
  final String email;
  final String password;
  final String course;
  final String courseCode;
  final String role;
  final String branch;
  final String subAdminId;
  final String subAdminName;
  final String subAdminEmail;
  final String addedBy;
  final String createdAt;

  StudentUser({
    required this.id,
    required this.name,
    required this.btcId,
    required this.username,
    required this.email,
    required this.password,
    required this.course,
    required this.courseCode,
    this.role = 'User',
    this.branch = 'BTC',
    this.subAdminId = '',
    this.subAdminName = 'Sub Admin',
    this.subAdminEmail = '',
    this.addedBy = '',
    this.createdAt = '',
  });

  factory StudentUser.fromFirestore(Map<String, dynamic> data, String id) {
    return StudentUser(
      id: id,
      name: data['name'] ?? '',
      btcId: data['btcId'] ?? data['username'] ?? '',
      username: data['username'] ?? data['btcId'] ?? '',
      email: data['email'] ?? '',
      password: data['password'] ?? '',
      course: data['course'] ?? '',
      courseCode: data['courseCode'] ?? (data['course'] != null ? data['course'].toString().split('-')[0].trim() : 'CP08'),
      role: data['role'] ?? 'User',
      branch: data['branch'] ?? 'BTC',
      subAdminId: data['subAdminId'] ?? '',
      subAdminName: data['subAdminName'] ?? 'Sub Admin',
      subAdminEmail: data['subAdminEmail'] ?? '',
      addedBy: data['addedBy'] ?? '',
      createdAt: data['createdAt'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'btcId': btcId,
      'username': username,
      'email': email,
      'password': password,
      'course': course,
      'courseCode': courseCode,
      'role': role,
      'branch': branch,
      'subAdminId': subAdminId,
      'subAdminName': subAdminName,
      'subAdminEmail': subAdminEmail,
      'addedBy': addedBy,
      'createdAt': createdAt,
    };
  }
}
