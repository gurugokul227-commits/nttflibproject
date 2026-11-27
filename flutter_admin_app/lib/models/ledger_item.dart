class LedgerItem {
  final String id;
  final String title;
  final String author;
  final String userName;
  final String userEmail;
  final String btcId;
  final String status; // 'issued', 'due', 'overdue', 'returned'
  final dynamic qty;
  final String issuedOn;
  final String dueDate;
  final String returnedOn;
  final String branch;
  final String coverImageBase64;
  final String bookId;

  LedgerItem({
    required this.id,
    required this.title,
    this.author = '',
    this.userName = '',
    this.userEmail = '',
    this.btcId = '',
    this.status = 'issued',
    this.qty = 1,
    this.issuedOn = '',
    this.dueDate = '',
    this.returnedOn = '',
    this.branch = 'BTC',
    this.coverImageBase64 = '',
    this.bookId = '',
  });

  factory LedgerItem.fromFirestore(Map<String, dynamic> data, String id) {
    final rawTitle = (data['titleBorrowed'] ?? data['title'] ?? data['bookTitle'] ?? data['bookName'] ?? '').toString().trim();
    final rawAuthor = (data['author'] ?? data['authorName'] ?? 'Author N/A').toString().trim();
    final rawUser = (data['memberName'] ?? data['userName'] ?? data['studentName'] ?? data['borrowerName'] ?? data['user'] ?? 'Member').toString().trim();
    final rawBtc = (data['contactInfo'] ?? data['btcId'] ?? data['btci'] ?? data['rollNo'] ?? '').toString().trim();
    final rawCover = (data['coverImageBase64'] ?? data['cover'] ?? data['bookCover'] ?? data['imageUrl'] ?? '').toString().trim();
    final rawStatus = (data['status'] ?? 'issued').toString().trim();
    final rawBranch = (data['branch'] ?? '').toString().trim();

    return LedgerItem(
      id: id,
      title: rawTitle.isNotEmpty ? rawTitle : 'Untitled Book',
      author: rawAuthor.isNotEmpty ? rawAuthor : 'Author N/A',
      userName: rawUser.isNotEmpty ? rawUser : 'Member',
      userEmail: (data['userEmail'] ?? data['email'] ?? '').toString(),
      btcId: rawBtc,
      status: rawStatus.isNotEmpty ? rawStatus : 'issued',
      qty: data['qty'] ?? 1,
      issuedOn: (data['issuedOn'] ?? '').toString(),
      dueDate: (data['dueDate'] ?? data['due'] ?? data['returnDate'] ?? data['expectedReturnDate'] ?? '').toString(),
      returnedOn: (data['returnedOn'] ?? '').toString(),
      branch: rawBranch.isNotEmpty ? rawBranch : 'BTC',
      coverImageBase64: rawCover,
      bookId: (data['bookId'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titleBorrowed': title,
      'title': title,
      'author': author,
      'memberName': userName,
      'userName': userName,
      'userEmail': userEmail,
      'contactInfo': btcId,
      'btcId': btcId,
      'status': status,
      'qty': qty,
      'issuedOn': issuedOn,
      'dueDate': dueDate,
      'returnedOn': returnedOn,
      'branch': branch,
      'coverImageBase64': coverImageBase64,
      'bookId': bookId,
    };
  }
}
