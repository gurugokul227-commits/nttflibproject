class MasterFile {
  final String id;
  final String course; // 'CP08', 'CP01', 'CP15'
  final dynamic year; // 1, 2, 3
  final dynamic semester; // 1, 2, 3, 4, 5, 6
  final String fileName;
  final String fileUrl;
  final String storagePath;
  final String branch;
  final String uploadedAt;
  final String uploadedBy;

  MasterFile({
    required this.id,
    required this.course,
    required this.year,
    required this.semester,
    required this.fileName,
    required this.fileUrl,
    required this.storagePath,
    this.branch = 'BTC',
    this.uploadedAt = '',
    this.uploadedBy = '',
  });

  int get yearNum {
    if (year is int) return year;
    if (year is String) return int.tryParse(year) ?? 1;
    return 1;
  }

  int get semesterNum {
    if (semester is int) return semester;
    if (semester is String) {
      final clean = semester.toString().replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(clean) ?? 1;
    }
    return 1;
  }

  factory MasterFile.fromFirestore(Map<String, dynamic> data, String id) {
    return MasterFile(
      id: id,
      course: data['course'] ?? '',
      year: data['year'] ?? 1,
      semester: data['semester'] ?? 1,
      fileName: data['fileName'] ?? '',
      fileUrl: data['fileUrl'] ?? '',
      storagePath: data['storagePath'] ?? '',
      branch: data['branch'] ?? 'BTC',
      uploadedAt: data['uploadedAt'] ?? '',
      uploadedBy: data['uploadedBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'course': course,
      'year': year,
      'semester': semester,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'storagePath': storagePath,
      'branch': branch,
      'uploadedAt': uploadedAt,
      'uploadedBy': uploadedBy,
    };
  }
}
