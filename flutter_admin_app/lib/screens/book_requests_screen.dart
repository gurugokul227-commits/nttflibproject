import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../models/notification_item.dart';
import '../providers/books_provider.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';

class BookRequestsScreen extends StatefulWidget {
  const BookRequestsScreen({super.key});

  @override
  State<BookRequestsScreen> createState() => _BookRequestsScreenState();
}

class _BookRequestsScreenState extends State<BookRequestsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _filter = 'Pending'; // 'Pending' by default as required; 'All', 'Approved', 'Rejected'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(
    String reqId,
    String bookTitle,
    String studentName,
    String newStatus, {
    String btcId = '',
    String course = '',
    String bookId = '',
    String cover = '',
  }) async {
    final isApprove = newStatus.toLowerCase() == 'approved' || newStatus.toLowerCase() == 'accepted';
    final actionName = isApprove ? 'Approve' : 'Reject';
    final statusString = isApprove ? 'accepted' : 'rejected';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$actionName Request', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to $actionName the book request for "$bookTitle" by $studentName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isApprove ? const Color(0xFF10B981) : const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionName),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final nowIso = DateTime.now().toIso8601String();
      await FirebaseFirestore.instance.collection('book_requests').doc(reqId).update({
        'status': statusString,
        'reviewedAt': nowIso,
        'reviewedBy': 'Admin',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // If approved, create entry in ledger to keep admin app and web app completely in sync
      if (isApprove) {
        final dueDateStr = DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 14)));
        await FirebaseFirestore.instance.collection('ledger').add({
          'titleBorrowed': bookTitle,
          'title': bookTitle,
          'memberName': studentName,
          'userName': studentName,
          'contactInfo': btcId.isNotEmpty ? btcId : studentName,
          'btcId': btcId,
          'dueDate': dueDateStr,
          'issuedOn': nowIso,
          'qty': 1,
          'status': 'issued',
          'branch': 'BTC',
          'coverImageBase64': cover,
          'bookId': bookId,
        });

        // Update book status in books collection
        if (bookId.isNotEmpty) {
          try {
            await FirebaseFirestore.instance.collection('books').doc(bookId).update({
              'status': 'Issued',
            });
          } catch (_) {}
        } else {
          try {
            final q = await FirebaseFirestore.instance.collection('books').where('title', isEqualTo: bookTitle).limit(1).get();
            if (q.docs.isNotEmpty) {
              await q.docs.first.reference.update({'status': 'Issued'});
            }
          } catch (_) {}
        }
      }

      final now = DateFormat('MMM d, yyyy • h:mm a').format(DateTime.now());
      await _firestoreService.createNotification(NotificationItem(
        id: '',
        title: isApprove ? 'Book Request Approved' : 'Book Request Rejected',
        message: 'Request for "$bookTitle" by $studentName has been ${isApprove ? "Approved" : "Rejected"}.',
        type: isApprove ? 'request_approved' : 'request_rejected',
        icon: isApprove ? 'check' : 'close',
        color: isApprove ? '#10B981' : '#EF4444',
        actorName: 'Admin',
        actorRole: 'Admin',
        targetTitle: bookTitle,
        timestamp: now,
      ));

      await NotificationService().showNotification(
        id: reqId.hashCode,
        title: isApprove ? 'Book Request Approved ✅' : 'Book Request Rejected ❌',
        body: 'Request for "$bookTitle" by $studentName was ${isApprove ? "approved" : "rejected"}.',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request for "$bookTitle" was ${isApprove ? "Approved" : "Rejected"}!'),
          backgroundColor: isApprove ? const Color(0xFF10B981) : Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating request: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildBookCover(String coverRaw, String bookTitle, List<Book> allBooks) {
    String coverSrc = coverRaw.trim();

    if (coverSrc.isEmpty) {
      final cleanTitle = bookTitle.trim().toLowerCase();
      try {
        final match = allBooks.firstWhere(
          (b) => b.title.trim().toLowerCase() == cleanTitle ||
                 b.title.toLowerCase().contains(cleanTitle) ||
                 cleanTitle.contains(b.title.toLowerCase()),
        );
        coverSrc = match.coverImageBase64.trim();
      } catch (_) {}
    }

    if (coverSrc.isNotEmpty) {
      if (coverSrc.startsWith('http://') || coverSrc.startsWith('https://')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            coverSrc,
            width: 48,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildFallbackCover(bookTitle),
          ),
        );
      }
      try {
        final cleanBase64 = coverSrc.contains(',') ? coverSrc.split(',')[1] : coverSrc;
        final bytes = base64Decode(cleanBase64);
        return Container(
          width: 48,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              bytes,
              width: 48,
              height: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildFallbackCover(bookTitle),
            ),
          ),
        );
      } catch (_) {}
    }

    return _buildFallbackCover(bookTitle);
  }

  Widget _buildFallbackCover(String title) {
    final colors = [
      [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
      [const Color(0xFF065F46), const Color(0xFF10B981)],
      [const Color(0xFF7C2D12), const Color(0xFFF97316)],
      [const Color(0xFF581C87), const Color(0xFF8B5CF6)],
    ];
    final pair = colors[title.hashCode.abs() % colors.length];

    return Container(
      width: 48,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pair,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: pair[0].withValues(alpha: 0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 12),
          Text(
            title.isNotEmpty ? title : 'Book',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(3),
            ),
            child: const Text(
              'NTTF',
              style: TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isDark) {
    final isSelected = _filter == label;
    final accent = AppTheme.accentBlue(context);
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? accent
              : (isDark ? AppTheme.elevatedSurface(context) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(20),
          border: isDark && !isSelected
              ? Border.all(color: AppTheme.borderSubtle(context))
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppTheme.secondaryText(context),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allBooks = context.watch<BooksProvider>().books;

    final isDark = AppTheme.isDark(context);
    final bgColor = AppTheme.scaffoldBg(context);
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const CustomAppBar(title: 'Book Requests'),
      drawer: const CustomNavDrawer(currentRoute: '/book-requests'),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 1),
      body: Column(
        children: [
          // 1. SEARCH & FILTER HEADER
          Container(
            color: cardBg,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.secondaryBg(context) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: isDark ? Border.all(color: cardBorder) : null,
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(color: textColor, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search by book title or student name...',
                      hintStyle: TextStyle(color: subTextColor, fontSize: 13),
                      prefixIcon: Icon(Icons.search_rounded, color: subTextColor, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear_rounded, color: subTextColor, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildFilterChip('Pending', isDark),
                    const SizedBox(width: 8),
                    _buildFilterChip('Approved', isDark),
                    const SizedBox(width: 8),
                    _buildFilterChip('Rejected', isDark),
                    const SizedBox(width: 8),
                    _buildFilterChip('All', isDark),
                  ],
                ),
              ],
            ),
          ),

          // 2. LIVE REQUESTS STREAM
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _firestoreService.streamBookRequests(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allReqs = snapshot.data ?? [];
                final query = _searchController.text.trim().toLowerCase();

                final filteredReqs = allReqs.where((doc) {
                  final title = (doc['bookTitle'] ?? doc['title'] ?? doc['bookName'] ?? '').toString().toLowerCase();
                  final student = (doc['studentName'] ?? doc['userName'] ?? doc['name'] ?? '').toString().toLowerCase();
                  final status = (doc['status'] ?? 'pending').toString().toLowerCase();

                  if (_filter == 'Pending' && status != 'pending') {
                    return false;
                  } else if (_filter == 'Approved' && status != 'approved' && status != 'accepted') {
                    return false;
                  } else if (_filter == 'Rejected' && status != 'rejected') {
                    return false;
                  }

                  if (query.isNotEmpty) {
                    if (!title.contains(query) && !student.contains(query)) {
                      return false;
                    }
                  }

                  return true;
                }).toList();

                if (filteredReqs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_rounded, size: 64, color: Colors.blue.shade200),
                        const SizedBox(height: 12),
                        Text(
                          _filter == 'Pending'
                              ? 'No pending book requests'
                              : 'No book requests found',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'New requests from students will appear here in real-time.',
                          style: TextStyle(fontSize: 13, color: subTextColor),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredReqs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final req = filteredReqs[index];
                    final reqId = req['id'] as String;
                    final bookTitle = (req['bookTitle'] ?? req['title'] ?? req['bookName'] ?? 'Untitled Book').toString();
                    final studentName = (req['studentName'] ?? req['userName'] ?? req['name'] ?? 'Student').toString();
                    final btcId = (req['btcId'] ?? req['btci'] ?? req['contactInfo'] ?? '').toString();
                    final course = (req['course'] ?? req['branch'] ?? '').toString();
                    final rawStatus = (req['status'] ?? 'pending').toString().toLowerCase();
                    final isPending = rawStatus == 'pending';
                    final isApproved = rawStatus == 'approved' || rawStatus == 'accepted';
                    final dueDate = (req['dueDate'] ?? '').toString();
                    final rawCover = (req['bookCover'] ?? req['coverImageBase64'] ?? req['cover'] ?? req['imageUrl'] ?? '').toString();
                    final bookId = (req['bookId'] ?? '').toString();

                    Color statusBg = AppTheme.warningBg(context);
                    Color statusText = AppTheme.warningText(context);
                    String statusLabel = 'Pending';

                    if (isApproved) {
                      statusBg = AppTheme.successBg(context);
                      statusText = AppTheme.successText(context);
                      statusLabel = 'Approved';
                    } else if (rawStatus == 'rejected') {
                      statusBg = AppTheme.errorBg(context);
                      statusText = AppTheme.errorText(context);
                      statusLabel = 'Rejected';
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder),
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header: Cover + Book Title + Status Badge
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildBookCover(rawCover, bookTitle, allBooks),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bookTitle,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Requested by: $studentName',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: subTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusBg,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: statusText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Details row: BTC ID + Course / Due Date
                          Row(
                            children: [
                              if (btcId.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    btcId,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (course.isNotEmpty) ...[
                                Text(
                                  course,
                                  style: TextStyle(fontSize: 12, color: subTextColor),
                                ),
                                const SizedBox(width: 8),
                              ],
                              const Spacer(),
                              Icon(Icons.calendar_today_rounded, size: 13, color: subTextColor),
                              const SizedBox(width: 4),
                              Text(
                                dueDate.isNotEmpty ? 'Due: $dueDate' : '14 Days Loan',
                                style: TextStyle(fontSize: 11, color: subTextColor, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),

                          // Action Buttons (Only for Pending requests)
                          if (isPending) ...[
                            const SizedBox(height: 14),
                            Divider(height: 1, color: cardBorder),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFEF4444),
                                    side: const BorderSide(color: Color(0xFFEF4444)),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  icon: const Icon(Icons.close_rounded, size: 16),
                                  label: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
                                  onPressed: () => _updateStatus(
                                    reqId,
                                    bookTitle,
                                    studentName,
                                    'Rejected',
                                    btcId: btcId,
                                    course: course,
                                    bookId: bookId,
                                    cover: rawCover,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF10B981),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  icon: const Icon(Icons.check_rounded, size: 16),
                                  label: const Text('Approve', style: TextStyle(fontWeight: FontWeight.bold)),
                                  onPressed: () => _updateStatus(
                                    reqId,
                                    bookTitle,
                                    studentName,
                                    'Approved',
                                    btcId: btcId,
                                    course: course,
                                    bookId: bookId,
                                    cover: rawCover,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
