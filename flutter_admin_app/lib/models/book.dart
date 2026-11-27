class Book {
  final String id;
  final String title;
  final String author;
  final String description;
  final String status;
  final dynamic qty;
  final String coverImageBase64;
  final String branch;
  final String createdAt;

  Book({
    required this.id,
    required this.title,
    required this.author,
    this.description = '',
    this.status = 'Available',
    this.qty = 1,
    this.coverImageBase64 = '',
    this.branch = 'BTC',
    this.createdAt = '',
  });

  int get quantity {
    if (qty is int) {
      final val = qty as int;
      return val <= 0 ? 1 : val;
    }
    if (qty is String) {
      final val = int.tryParse(qty as String) ?? 1;
      return val <= 0 ? 1 : val;
    }
    return 1;
  }

  factory Book.fromFirestore(Map<String, dynamic> data, String id) {
    final rawTitle = (data['title'] ?? data['titleBorrowed'] ?? data['bookTitle'] ?? data['bookName'] ?? data['name'] ?? '').toString().trim();
    final rawAuthor = (data['author'] ?? data['authorName'] ?? 'Author N/A').toString().trim();
    final rawCover = (data['coverImageBase64'] ?? data['cover'] ?? data['coverImage'] ?? data['imageUrl'] ?? data['bookCover'] ?? '').toString().trim();
    final rawStatus = (data['status'] ?? 'Available').toString().trim();
    final rawBranch = (data['branch'] ?? '').toString().trim();

    return Book(
      id: id,
      title: rawTitle.isNotEmpty ? rawTitle : 'Untitled Book',
      author: rawAuthor.isNotEmpty ? rawAuthor : 'Author N/A',
      description: (data['description'] ?? '').toString(),
      status: rawStatus.isNotEmpty ? rawStatus : 'Available',
      qty: data['qty'] ?? 1,
      coverImageBase64: rawCover,
      branch: rawBranch.isNotEmpty ? rawBranch : 'BTC',
      createdAt: (data['createdAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'author': author,
      'description': description,
      'status': status,
      'qty': qty,
      'coverImageBase64': coverImageBase64,
      'branch': branch,
      'createdAt': createdAt,
    };
  }

  Book copyWith({
    String? title,
    String? author,
    String? description,
    String? status,
    dynamic qty,
    String? coverImageBase64,
    String? branch,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      author: author ?? this.author,
      description: description ?? this.description,
      status: status ?? this.status,
      qty: qty ?? this.qty,
      coverImageBase64: coverImageBase64 ?? this.coverImageBase64,
      branch: branch ?? this.branch,
      createdAt: createdAt,
    );
  }
}
