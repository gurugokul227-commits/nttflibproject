class StoryComicBook {
  final String id;
  final String title;
  final String category; // 'Story Book' or 'Comic Book'
  final String coverImageBase64;
  final String pdfUrl;
  final String storagePath;
  final String fileName;
  final String branch;
  final String createdAt;

  StoryComicBook({
    required this.id,
    required this.title,
    required this.category,
    this.coverImageBase64 = '',
    required this.pdfUrl,
    required this.storagePath,
    required this.fileName,
    this.branch = 'BTC',
    this.createdAt = '',
  });

  factory StoryComicBook.fromFirestore(Map<String, dynamic> data, String id) {
    return StoryComicBook(
      id: id,
      title: data['title'] ?? '',
      category: data['category'] ?? 'Story Book',
      coverImageBase64: data['coverImageBase64'] ?? '',
      pdfUrl: data['pdfUrl'] ?? '',
      storagePath: data['storagePath'] ?? '',
      fileName: data['fileName'] ?? '',
      branch: data['branch'] ?? 'BTC',
      createdAt: data['createdAt'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'category': category,
      'coverImageBase64': coverImageBase64,
      'pdfUrl': pdfUrl,
      'storagePath': storagePath,
      'fileName': fileName,
      'branch': branch,
      'createdAt': createdAt,
    };
  }
}
