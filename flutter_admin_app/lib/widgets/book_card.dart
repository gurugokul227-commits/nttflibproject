import 'dart:convert';
import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import '../models/book.dart';
import '../theme/app_theme.dart';

class BookCard extends StatelessWidget {
  final Book book;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const BookCard({
    super.key,
    required this.book,
    this.onEdit,
    this.onDelete,
  });

  Widget _buildCoverImage() {
    final raw = book.coverImageBase64.trim();
    if (raw.isNotEmpty) {
      if (raw.startsWith('http://') || raw.startsWith('https://')) {
        return Image.network(
          raw,
          width: 80,
          height: 105,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackCover(),
        );
      }
      try {
        final cleanBase64 = raw.contains(',') ? raw.split(',')[1] : raw;
        final bytes = base64Decode(cleanBase64);
        return Image.memory(
          bytes,
          width: 80,
          height: 105,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackCover(),
        );
      } catch (_) {
        return _buildFallbackCover();
      }
    }
    return _buildFallbackCover();
  }

  Widget _buildFallbackCover() {
    final colors = [
      [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
      [const Color(0xFF065F46), const Color(0xFF10B981)],
      [const Color(0xFF7C2D12), const Color(0xFFF97316)],
      [const Color(0xFF581C87), const Color(0xFF8B5CF6)],
    ];
    final pair = colors[book.title.hashCode.abs() % colors.length];

    return Container(
      width: 80,
      height: 105,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pair,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.menu_book_rounded, color: Colors.white, size: 24),
          const SizedBox(height: 4),
          Text(
            book.title.isNotEmpty ? book.title : 'Book',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = book.status.toLowerCase() == 'available' && book.quantity > 0;
    final isDark = AppTheme.isDark(context);
    final cardBg = isDark ? AppConstants.darkCard : Colors.white;
    final cardBorder = isDark ? AppConstants.darkBorder : const Color(0xFFE9EDF7);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _buildCoverImage(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isAvailable
                            ? AppTheme.successBg(context)
                            : AppTheme.errorBg(context),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isAvailable ? 'Available' : 'Issued',
                        style: TextStyle(
                          color: isAvailable
                              ? AppTheme.successText(context)
                              : AppTheme.errorText(context),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: accent.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        '${book.quantity} ${book.quantity == 1 ? "copy" : "copies"}',
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  book.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'By ${book.author}',
                  style: TextStyle(
                    fontSize: 12,
                    color: subTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onEdit != null)
                      IconButton(
                        icon: Icon(Icons.edit_outlined, size: 18, color: accent),
                        onPressed: onEdit,
                        tooltip: 'Edit Book',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    if (onDelete != null) ...[
                      const SizedBox(width: 14),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                        onPressed: onDelete,
                        tooltip: 'Delete Book',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
