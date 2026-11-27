class AdminUser {
  final String uid;
  final String displayName;
  final String email;
  final String role;
  final String branch;
  final String photoURL;
  final String phone;
  final String lastLogin;
  final String memberSince;
  final String loginMethod;

  AdminUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.role = 'Admin',
    this.branch = 'BTC',
    this.photoURL = '',
    this.phone = '+91 98765 43210',
    this.lastLogin = '',
    this.memberSince = '',
    this.loginMethod = 'email_password',
  });

  factory AdminUser.fromFirestore(Map<String, dynamic> data, String id) {
    return AdminUser(
      uid: id,
      displayName: data['displayName'] ?? data['name'] ?? 'Admin User',
      email: data['email'] ?? '',
      role: data['role'] ?? 'Admin',
      branch: data['branch'] ?? 'BTC',
      photoURL: data['photoURL'] ?? '',
      phone: data['phone'] ?? '+91 98765 43210',
      lastLogin: data['lastLogin'] ?? '',
      memberSince: data['memberSince'] ?? data['createdAt'] ?? '',
      loginMethod: data['loginMethod'] ?? 'email_password',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'role': role,
      'branch': branch,
      'photoURL': photoURL,
      'phone': phone,
      'lastLogin': lastLogin,
      'memberSince': memberSince,
      'loginMethod': loginMethod,
    };
  }

  AdminUser copyWith({
    String? displayName,
    String? email,
    String? branch,
    String? photoURL,
    String? phone,
    String? lastLogin,
  }) {
    return AdminUser(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      role: role,
      branch: branch ?? this.branch,
      photoURL: photoURL ?? this.photoURL,
      phone: phone ?? this.phone,
      lastLogin: lastLogin ?? this.lastLogin,
      memberSince: memberSince,
      loginMethod: loginMethod,
    );
  }
}
