class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String type;
  final String icon;
  final String color;
  final String actorName;
  final String actorRole;
  final String targetTitle;
  final String branch;
  final String timestamp;
  final bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    this.type = 'general',
    this.icon = 'book',
    this.color = '#216FE8',
    this.actorName = 'Admin',
    this.actorRole = 'Admin',
    this.targetTitle = '',
    this.branch = 'BTC',
    this.timestamp = '',
    this.isRead = false,
  });

  factory NotificationItem.fromFirestore(Map<String, dynamic> data, String id) {
    return NotificationItem(
      id: id,
      title: (data['title'] ?? '').toString(),
      message: (data['message'] ?? '').toString(),
      type: (data['type'] ?? 'general').toString(),
      icon: (data['icon'] ?? 'book').toString(),
      color: (data['color'] ?? '#216FE8').toString(),
      actorName: (data['actorName'] ?? 'Admin').toString(),
      actorRole: (data['actorRole'] ?? 'Admin').toString(),
      targetTitle: (data['targetTitle'] ?? '').toString(),
      branch: (data['branch'] ?? 'BTC').toString(),
      timestamp: (data['timestamp'] ?? data['createdAt'] ?? '').toString(),
      isRead: data['isRead'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'message': message,
      'type': type,
      'icon': icon,
      'color': color,
      'actorName': actorName,
      'actorRole': actorRole,
      'targetTitle': targetTitle,
      'branch': branch,
      'timestamp': timestamp,
      'isRead': isRead,
    };
  }
}
