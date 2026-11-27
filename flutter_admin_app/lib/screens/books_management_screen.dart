import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../models/story_comic_book.dart';
import '../providers/books_provider.dart';
import '../providers/story_comic_provider.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/floating_ai_button.dart';
import 'story_comic_screen.dart';
import 'pdf_preview_screen.dart';

class BooksManagementScreen extends StatefulWidget {
  const BooksManagementScreen({super.key});

  @override
  State<BooksManagementScreen> createState() => _BooksManagementScreenState();
}

class _BooksManagementScreenState extends State<BooksManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _comicSearchController = TextEditingController();
  int _activePillTab = 0; // 0: Books, 1: Comic (matching Image 1)

  @override
  void dispose() {
    _searchController.dispose();
    _comicSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booksProvider = context.watch<BooksProvider>();
    final realBooks = booksProvider.books;

    final storyProvider = context.watch<StoryComicProvider>();
    final storiesList = storyProvider.stories;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B132B) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final searchBg = isDark ? const Color(0xFF0F172A) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const CustomAppBar(
        title: 'Books',
        showLogoLeading: false,
      ),
      drawer: const CustomNavDrawer(currentRoute: '/books'),
      floatingActionButton: const FloatingAiButton(),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 1),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. SECTION TITLE: "Books" with blue book icon
            Row(
              children: [
                const Icon(Icons.menu_book_rounded, color: Color(0xFF2563EB), size: 24),
                const SizedBox(width: 10),
                Text(
                  _activePillTab == 0 ? 'Library Books' : 'Story & Comic Books',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Inter',
                  ),
                ),
                const Spacer(),
                Text(
                  _activePillTab == 0 ? '${realBooks.length} Total' : '${storiesList.length} Total',
                  style: TextStyle(
                    color: subTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 2. SEGMENTED PILL TOGGLE MATCHING IMAGE 1
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _activePillTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                      decoration: BoxDecoration(
                        color: _activePillTab == 0 ? const Color(0xFF2563EB) : Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: _activePillTab == 0
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        'Books',
                        style: TextStyle(
                          color: _activePillTab == 0 ? Colors.white : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E293B)),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => setState(() => _activePillTab = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                      decoration: BoxDecoration(
                        color: _activePillTab == 1 ? const Color(0xFF2563EB) : Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: _activePillTab == 1
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        'Comic',
                        style: TextStyle(
                          color: _activePillTab == 1 ? Colors.white : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E293B)),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. SEARCH INPUT BAR
            Container(
              decoration: BoxDecoration(
                color: searchBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: TextField(
                controller: _activePillTab == 0 ? _searchController : _comicSearchController,
                onChanged: (val) {
                  if (_activePillTab == 0) {
                    booksProvider.setSearchQuery(val);
                  } else {
                    storyProvider.setSearchQuery(val);
                  }
                },
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: _activePillTab == 0
                      ? 'Search books by title, author...'
                      : 'Search story or comic title...',
                  hintStyle: TextStyle(color: subTextColor, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: subTextColor, size: 20),
                  suffixIcon: (_activePillTab == 0 ? _searchController.text.isNotEmpty : _comicSearchController.text.isNotEmpty)
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 18, color: subTextColor),
                          onPressed: () {
                            if (_activePillTab == 0) {
                              _searchController.clear();
                              booksProvider.setSearchQuery('');
                            } else {
                              _comicSearchController.clear();
                              storyProvider.setSearchQuery('');
                            }
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 4. ACTION BUTTON
            if (_activePillTab == 0)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, '/add-edit-book');
                  },
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Add New Book',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => StoryComicScreen.openAddStoryDialog(context),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                  label: const Text(
                    'Add Story / Comic Book',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 20),

            // 5. CONTENT AREA
            if (_activePillTab == 0) ...[
              // Library Books List
              if (booksProvider.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF2563EB)),
                  ),
                )
              else if (realBooks.isNotEmpty)
                ...realBooks.map((b) => _buildRealBookCard(context, b))
              else
                _buildEmptyState('No Books Found', 'No books cataloged in Firestore yet.\nTap "+ Add New Book" to add your first book.', cardBg, cardBorder, textColor, subTextColor),
            ] else ...[
              // Story & Comic Cards without empty space
              if (storyProvider.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF2563EB)),
                  ),
                )
              else if (storiesList.isNotEmpty)
                LayoutBuilder(
                  builder: (ctx, constraints) {
                    final crossAxisCount = constraints.maxWidth > 700 ? 4 : (constraints.maxWidth > 500 ? 3 : 2);
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: storiesList.length,
                      itemBuilder: (ctx, i) {
                        return _buildStoryGridCardCompact(context, storiesList[i], storyProvider);
                      },
                    );
                  },
                )
              else
                _buildEmptyState('No Story or Comic Books Found', 'Tap "+ Add Story / Comic Book" to upload a PDF story or comic.', cardBg, cardBorder, textColor, subTextColor),
            ],

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  /// Decode and render book cover image (Base64 JPEG data URI or Network URL) with fallback
  Widget _buildBookCover(Book book, {double width = 56, double height = 76}) {
    if (book.coverImageBase64.isNotEmpty) {
      try {
        final raw = book.coverImageBase64.trim();
        if (raw.startsWith('http://') || raw.startsWith('https://')) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              raw,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildFallbackCover(book, width, height),
            ),
          );
        }

        final cleanBase64 = raw.contains(',') ? raw.split(',')[1] : raw;
        final bytes = base64Decode(cleanBase64);
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              bytes,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildFallbackCover(book, width, height),
            ),
          ),
        );
      } catch (_) {
        return _buildFallbackCover(book, width, height);
      }
    }
    return _buildFallbackCover(book, width, height);
  }

  /// Stylized gradient book cover with title and branch tag when cover is missing
  Widget _buildFallbackCover(Book book, double width, double height) {
    final colors = [
      [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
      [const Color(0xFF065F46), const Color(0xFF10B981)],
      [const Color(0xFF7C2D12), const Color(0xFFF97316)],
      [const Color(0xFF581C87), const Color(0xFF8B5CF6)],
      [const Color(0xFF831843), const Color(0xFFEC4899)],
    ];
    final pair = colors[book.title.hashCode.abs() % colors.length];

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pair,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: pair[0].withValues(alpha: 0.22),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 14),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              book.branch.isNotEmpty ? book.branch : 'NTTF',
              style: const TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealBookCard(BuildContext context, Book book) {
    final authorDisplay = book.author.trim().isNotEmpty
        ? book.author
        : (book.branch.trim().isNotEmpty ? 'NTTF ${book.branch} Library' : 'Technical Reference');

    final isAvailable = book.status.toLowerCase() == 'available' && book.quantity > 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return InkWell(
      onTap: () => _showBookDetailsSheet(context, book),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cardBorder, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Genuine Book Cover (Base64 JPEG or Gradient)
            _buildBookCover(book, width: 52, height: 72),
            const SizedBox(width: 14),

            // Title & Author/Library
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person_outline_rounded, size: 13, color: subTextColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          authorDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: subTextColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Available Badge & Copies
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFDCFCE7))
                        : (isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFEE2E2)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    book.status,
                    style: TextStyle(
                      color: isAvailable
                          ? (isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A))
                          : (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626)),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${book.quantity} Copies',
                      style: TextStyle(
                        color: subTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: subTextColor, size: 16),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showBookDetailsSheet(BuildContext context, Book book) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final tagBg = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBookCover(book, width: 80, height: 112),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.author.isNotEmpty ? book.author : 'NTTF ${book.branch} Library',
                        style: TextStyle(fontSize: 13, color: subTextColor),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E3A8A) : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Branch: ${book.branch}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: tagBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Qty: ${book.quantity}',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: subTextColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (book.description.isNotEmpty) ...[
              Text(
                'Description',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor),
              ),
              const SizedBox(height: 4),
              Text(
                book.description,
                style: TextStyle(fontSize: 12, color: subTextColor, height: 1.4),
              ),
              const SizedBox(height: 18),
            ],
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, '/add-edit-book', arguments: book);
                },
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit Book Details', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String message, Color cardBg, Color cardBorder, Color textColor, Color subTextColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.menu_book_rounded, color: Color(0xFF2563EB), size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: subTextColor,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryGridCardCompact(BuildContext context, StoryComicBook story, StoryComicProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    Widget coverWidget;
    if (story.coverImageBase64.isNotEmpty) {
      try {
        final clean = story.coverImageBase64.contains(',')
            ? story.coverImageBase64.split(',')[1]
            : story.coverImageBase64;
        final bytes = base64Decode(clean);
        coverWidget = Image.memory(
          bytes,
          width: double.infinity,
          height: 130,
          fit: BoxFit.cover,
        );
      } catch (_) {
        coverWidget = _buildFallbackStoryCover(height: 130);
      }
    } else {
      coverWidget = _buildFallbackStoryCover(height: 130);
    }

    final isStory = story.category.toLowerCase().contains('story');

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover Image with Badge & Delete Overlay
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                child: coverWidget,
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isStory ? const Color(0xFF7C3AED) : const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(
                    isStory ? 'Story' : 'Comic',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                    onPressed: () async {
                      final confirm = await ConfirmDialog.show(
                        context,
                        title: 'Delete Book?',
                        message: 'Permanently remove "${story.title}" and its PDF from storage?',
                      );
                      if (confirm) {
                        await provider.deleteStoryComic(story);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),

          // Title & Action without empty space
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  story.title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  story.fileName,
                  style: TextStyle(color: subTextColor, fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                    label: const Text('Read PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      if (story.pdfUrl.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PdfPreviewScreen(title: story.title, pdfUrl: story.pdfUrl),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('No PDF document attached to this book.')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackStoryCover({double height = 130}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.auto_stories_rounded, color: Colors.white70, size: 36),
      ),
    );
  }
}
