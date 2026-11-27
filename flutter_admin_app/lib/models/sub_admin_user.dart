class SubAdminUser {
  final String id;
  final String name;
  final String username;
  final String email;
  final String password;
  final String course;
  final String courseCode;
  final String role;
  final String branch;
  final String addedBy;
  final String createdAt;

  SubAdminUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.password,
    required this.course,
    required this.courseCode,
    this.role = 'Sub Admin',
    this.branch = 'BTC',
    this.addedBy = '',
    this.createdAt = '',
  });

  factory SubAdminUser.fromFirestore(Map<String, dynamic> data, String id) {
    return SubAdminUser(
      id: id,
      name: data['name'] ?? '',
      username: data['username'] ?? '',
      email: data['email'] ?? '',
      password: data['password'] ?? '',
      course: data['course'] ?? '',
      courseCode: data['courseCode'] ?? (data['course'] != null ? data['course'].toString().split('-')[0].trim() : 'CP08'),
      role: data['role'] ?? 'Sub Admin',
      branch: data['branch'] ?? 'BTC',
      addedBy: data['addedBy'] ?? '',
      createdAt: data['createdAt'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'username': username,
      'email': email,
      'password': password,
      'course': course,
      'courseCode': courseCode,
      'role': role,
      'branch': branch,
      'addedBy': addedBy,
      'createdAt': createdAt,
    };
  }
}
