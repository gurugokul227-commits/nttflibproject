import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../models/ledger_item.dart';
import '../models/notification_item.dart';
import '../providers/books_provider.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';

class DueBooksScreen extends StatefulWidget {
  const DueBooksScreen({super.key});

  @override
  State<DueBooksScreen> createState() => _DueBooksScreenState();
}

class _DueBooksScreenState extends State<DueBooksScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _filter = 'Due Soon'; // 'Due Soon' by default as required; 'All', 'Overdue'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _sendReminder(LedgerItem item) async {
    final now = DateFormat('MMM d, yyyy • h:mm a').format(DateTime.now());
    await _firestoreService.createNotification(NotificationItem(
      id: '',
      title: 'Return Reminder: ${item.title}',
      message: 'Reminder sent to ${item.userName.isNotEmpty ? item.userName : item.btcId} for book "${item.title}". Due date was ${item.dueDate}.',
      type: 'due_reminder',
      icon: 'clock',
      color: '#EF4444',
      actorName: 'Admin',
      actorRole: 'Admin',
      targetTitle: item.title,
      branch: item.branch,
      timestamp: now,
    ));

    await NotificationService().showNotification(
      id: item.hashCode,
      title: 'Due Book Reminder Sent ⏰',
      body: 'Reminder sent to ${item.userName} for "${item.title}".',
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Return reminder sent to ${item.userName}!'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _markReturned(LedgerItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Return', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to mark "${item.title}" as returned?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final nowFormatted = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await FirebaseFirestore.instance.collection('ledger').doc(item.id).update({
        'status': 'Returned',
        'returnedOn': nowFormatted,
      });

      // Update book inventory in books collection
      try {
        final query = await FirebaseFirestore.instance
            .collection('books')
            .where('title', isEqualTo: item.title)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          final doc = query.docs.first;
          final currentQty = (doc.data()['qty'] is int)
              ? doc.data()['qty'] as int
              : (int.tryParse(doc.data()['qty']?.toString() ?? '1') ?? 1);
          await doc.reference.update({
            'status': 'Available',
            'qty': currentQty + 1,
          });
        }
      } catch (_) {}

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Book "${item.title}" marked as Returned! Inventory updated.'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating status: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildBookCover(LedgerItem item, List<Book> allBooks) {
    String coverSrc = item.coverImageBase64.trim();

    if (coverSrc.isEmpty) {
      final cleanTitle = item.title.trim().toLowerCase();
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
            errorBuilder: (_, __, ___) => _buildFallbackCover(item.title, item.branch),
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
              errorBuilder: (_, __, ___) => _buildFallbackCover(item.title, item.branch),
            ),
          ),
        );
      } catch (_) {}
    }

    return _buildFallbackCover(item.title, item.branch);
  }

  Widget _buildFallbackCover(String title, String branch) {
    final colors = [
      [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
      [const Color(0xFF065F46), const Color(0xFF10B981)],
      [const Color(0xFF7C2D12), const Color(0xFFF97316)],
      [const Color(0xFF581C87), const Color(0xFF8B5CF6)],
      [const Color(0xFF831843), const Color(0xFFEC4899)],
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
            title,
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
            child: Text(
              branch.isNotEmpty ? branch : 'NTTF',
              style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold),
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final allBooks = context.watch<BooksProvider>().books;

    final isDark = AppTheme.isDark(context);
    final bgColor = AppTheme.scaffoldBg(context);
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const CustomAppBar(title: 'Due & Overdue Books'),
      drawer: const CustomNavDrawer(currentRoute: '/due-books'),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 1),
      body: Column(
        children: [
          // 1. SEARCH & FILTER HEADER
          Container(
            color: cardBg,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                // Search Input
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
                      hintText: 'Search by book, student name, or BTC ID...',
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

                // Filter Chips
                Row(
                  children: [
                    _buildFilterChip('Due Soon', isDark),
                    const SizedBox(width: 8),
                    _buildFilterChip('Overdue', isDark),
                    const SizedBox(width: 8),
                    _buildFilterChip('All', isDark),
                  ],
                ),
              ],
            ),
          ),

          // 2. LIVE FIRESTORE LEDGER LIST
          Expanded(
            child: StreamBuilder<List<LedgerItem>>(
              stream: _firestoreService.streamLedger(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allItems = snapshot.data ?? [];
                final query = _searchController.text.trim().toLowerCase();

                // Filter for books that are not already returned
                final dueItems = allItems.where((item) {
                  final status = item.status.toLowerCase();
                  if (status == 'returned' || status == 'completed' || status == 'cancelled') return false;

                  DateTime? dueDt;
                  if (item.dueDate.isNotEmpty) {
                    dueDt = DateTime.tryParse(item.dueDate);
                  }
                  if (dueDt == null && item.issuedOn.isNotEmpty) {
                    final issued = DateTime.tryParse(item.issuedOn);
                    if (issued != null) {
                      dueDt = issued.add(const Duration(days: 14));
                    }
                  }
                  if (dueDt == null) return false;

                  final dueDay = DateTime(dueDt.year, dueDt.month, dueDt.day);
                  final isOverdue = dueDay.isBefore(today);
                  final isDueSoon = !isOverdue && dueDay.difference(today).inDays <= 7;

                  if (_filter == 'Overdue' && !isOverdue) return false;
                  if (_filter == 'Due Soon' && !isDueSoon) return false;

                  if (query.isNotEmpty) {
                    final matchTitle = item.title.toLowerCase().contains(query);
                    final matchUser = item.userName.toLowerCase().contains(query);
                    final matchBtc = item.btcId.toLowerCase().contains(query);
                    final matchEmail = item.userEmail.toLowerCase().contains(query);
                    if (!matchTitle && !matchUser && !matchBtc && !matchEmail) return false;
                  }

                  return true;
                }).toList();

                // Sort by urgency ascending (nearest due / overdue first)
                dueItems.sort((a, b) {
                  final dtA = DateTime.tryParse(a.dueDate) ?? DateTime.now().add(const Duration(days: 14));
                  final dtB = DateTime.tryParse(b.dueDate) ?? DateTime.now().add(const Duration(days: 14));
                  return dtA.compareTo(dtB);
                });

                if (dueItems.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, size: 64, color: Colors.green.shade300),
                        const SizedBox(height: 12),
                        Text(
                          _filter == 'Overdue'
                              ? 'No overdue books found!'
                              : (_filter == 'Due Soon'
                                  ? 'No books due soon!'
                                  : 'No active due books found!'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'All library books are returned or in good standing.',
                          style: TextStyle(fontSize: 13, color: subTextColor),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: dueItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = dueItems[index];

                    DateTime? dueDt;
                    if (item.dueDate.isNotEmpty) {
                      dueDt = DateTime.tryParse(item.dueDate);
                    }
                    final dueDay = dueDt != null ? DateTime(dueDt.year, dueDt.month, dueDt.day) : today;
                    final isOverdue = dueDay.isBefore(today);
                    final daysDiff = dueDay.difference(today).inDays;

                    return Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isOverdue
                              ? AppTheme.errorText(context).withValues(alpha: 0.4)
                              : cardBorder,
                        ),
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
                          // Header: Cover + Title + Status Badge
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildBookCover(item, allBooks),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Author: ${item.author}',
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
                                  color: isOverdue
                                      ? AppTheme.errorBg(context)
                                      : AppTheme.warningBg(context),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isOverdue ? 'Overdue (${daysDiff.abs()}d)' : (daysDiff == 0 ? 'Due Today' : '$daysDiff days left'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isOverdue
                                        ? AppTheme.errorText(context)
                                        : AppTheme.warningText(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Borrower Info
                          Row(
                            children: [
                              Icon(Icons.person_outline_rounded, size: 16, color: subTextColor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${item.userName} ${item.btcId.isNotEmpty ? "(${item.btcId})" : ""}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              Icon(Icons.calendar_today_rounded, size: 14, color: subTextColor),
                              const SizedBox(width: 4),
                              Text(
                                'Due: ${item.dueDate.isNotEmpty ? item.dueDate : "N/A"}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isOverdue ? AppTheme.errorText(context) : subTextColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Actions
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  side: BorderSide(color: cardBorder),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.notifications_active_rounded, size: 16, color: Color(0xFFFF6B00)),
                                label: const Text(
                                  'Send Reminder',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFF6B00)),
                                ),
                                onPressed: () => _sendReminder(item),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF10B981),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text(
                                  'Mark Returned',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                                onPressed: () => _markReturned(item),
                              ),
                            ],
                          ),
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
