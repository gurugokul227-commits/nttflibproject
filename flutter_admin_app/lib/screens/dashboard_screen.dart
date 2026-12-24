import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../services/pwa_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/floating_ai_button.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Widget _buildCoverThumbnail(String coverData, String title, {double width = 44, double height = 60}) {
    final raw = coverData.trim();
    if (raw.isNotEmpty) {
      if (raw.startsWith('http://') || raw.startsWith('https://')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.network(
            raw,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildFallbackCover(title, width, height),
          ),
        );
      }
      try {
        final cleanBase64 = raw.contains(',') ? raw.split(',')[1] : raw;
        final bytes = base64Decode(cleanBase64);
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(
              bytes,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildFallbackCover(title, width, height),
            ),
          ),
        );
      } catch (_) {}
    }
    return _buildFallbackCover(title, width, height);
  }

  Widget _buildFallbackCover(String title, double width, double height) {
    final colors = [
      [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
      [const Color(0xFF065F46), const Color(0xFF10B981)],
      [const Color(0xFF7C2D12), const Color(0xFFF97316)],
      [const Color(0xFF581C87), const Color(0xFF8B5CF6)],
    ];
    final pair = colors[title.hashCode.abs() % colors.length];

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pair,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      padding: const EdgeInsets.all(4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.menu_book_rounded, color: Colors.white, size: 14),
          const SizedBox(height: 2),
          Text(
            title.isNotEmpty ? title : 'Book',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 7,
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
    final dash = context.watch<DashboardProvider>();
    final auth = context.watch<AuthProvider>();
    final adminName = auth.currentAdmin?.displayName ?? 'Admin';

    final isDark = AppTheme.isDark(context);
    final bgColor = isDark ? AppConstants.darkBgMain : const Color(0xFFF8FAFC);
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = isDark ? AppConstants.darkBorder : const Color(0xFFF1F5F9);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const CustomAppBar(title: 'NTTF BookSphere'),
      drawer: const CustomNavDrawer(currentRoute: '/dashboard'),
      floatingActionButton: const FloatingAiButton(),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 0),
      body: RefreshIndicator(
        onRefresh: () async {
          dash.initRealtimeStreams();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. HEADING
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Hello, $adminName',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('👋', style: TextStyle(fontSize: 20)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Manage your library efficiently',
                style: TextStyle(
                  color: subTextColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),

              if (kIsWeb)
                ListenableBuilder(
                  listenable: PwaService.instance,
                  builder: (ctx, _) {
                    final pwa = PwaService.instance;
                    if (!pwa.canInstall || pwa.isStandalone || pwa.installDismissed) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      margin: const EdgeInsets.only(bottom: 18),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppConstants.royalBlue.withValues(alpha: 0.28)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppConstants.royalBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.install_mobile_rounded, color: AppConstants.royalBlue, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Install NTTF BookSphere',
                                  style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Add to home screen for fast standalone access.',
                                  style: TextStyle(color: subTextColor, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: pwa.dismissInstallPrompt,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(0, 32),
                            ),
                            child: Text('Not now', style: TextStyle(fontSize: 11, color: subTextColor)),
                          ),
                          ElevatedButton(
                            onPressed: pwa.promptInstall,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppConstants.royalBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: const Size(0, 32),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Install', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    );
                  },
                ),

              // 2. DASHBOARD METRIC STAT CARDS (EXACT MATCH WITH WEB APPLICATION)
              // Row 1: Total Books (310) & Total Users (8)
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Total Books',
                      value: '${dash.totalBooks}',
                      icon: Icons.menu_book_rounded,
                      iconColor: const Color(0xFF8B5CF6),
                      onTap: () => Navigator.pushNamed(context, '/books'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                      title: 'Total Users',
                      value: '${dash.totalMembers}',
                      icon: Icons.people_rounded,
                      iconColor: const Color(0xFF10B981),
                      onTap: () => Navigator.pushNamed(context, '/users'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 2: Sub Admin (1) & Users (4)
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Sub Admin',
                      value: '${dash.totalSubAdmins}',
                      icon: Icons.shield_rounded,
                      iconColor: const Color(0xFFFF8A00),
                      onTap: () => Navigator.pushNamed(context, '/sub-admins'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                      title: 'Users',
                      value: '${dash.totalRegularUsers}',
                      icon: Icons.person_rounded,
                      iconColor: const Color(0xFFEF4444),
                      onTap: () => Navigator.pushNamed(context, '/users'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 3: Issued Books (3)
              StatCard(
                title: 'Issued Books',
                value: '${dash.totalIssued}',
                icon: Icons.auto_stories_rounded,
                iconColor: accent,
                subtitle: 'Active issued books in catalog',
                onTap: () => Navigator.pushNamed(context, '/books'),
              ),
              const SizedBox(height: 24),

              // 3. DUE BOOKS SECTION (EXACTLY 2 BOOKS PREVIEW)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.access_time_rounded, color: accent, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Due Soon Books',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/due-books'),
                    icon: Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                    label: Icon(Icons.arrow_forward_rounded, size: 14, color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (dash.dueBooksPreview.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 36, color: Colors.green.shade400),
                      const SizedBox(height: 8),
                      Text('No Due Soon Books', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text('No borrowed books are due soon.', style: TextStyle(color: subTextColor, fontSize: 12)),
                    ],
                  ),
                )
              else
                ...dash.dueBooksPreview.map((item) {
                  final daysLeft = item['daysLeft'] as int;
                  Color badgeBg = AppTheme.successBg(context);
                  Color badgeText = AppTheme.successText(context);
                  String badgeLabel = '$daysLeft days';

                  if (daysLeft < 0) {
                    badgeBg = AppTheme.errorBg(context);
                    badgeText = AppTheme.errorText(context);
                    badgeLabel = 'Overdue (${daysLeft.abs()}d)';
                  } else if (daysLeft == 0) {
                    badgeBg = AppTheme.errorBg(context);
                    badgeText = AppTheme.errorText(context);
                    badgeLabel = 'Today';
                  } else if (daysLeft <= 2) {
                    badgeBg = AppTheme.errorBg(context);
                    badgeText = AppTheme.errorText(context);
                    badgeLabel = '$daysLeft day${daysLeft > 1 ? "s" : ""}';
                  } else if (daysLeft <= 4) {
                    badgeBg = AppTheme.warningBg(context);
                    badgeText = AppTheme.warningText(context);
                    badgeLabel = '$daysLeft days';
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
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
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        _buildCoverThumbnail(item['cover'] as String? ?? '', item['title'] as String? ?? ''),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['title'] as String? ?? 'Untitled Book',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(Icons.person_outline_rounded, size: 13, color: subTextColor),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${item['borrower']} ${item['btcId'] != '' ? "(${item['btcId']})" : ""}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: subTextColor, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded, size: 12, color: subTextColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Due: ${item['dueDate']}',
                                    style: TextStyle(color: subTextColor, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            badgeLabel,
                            style: TextStyle(color: badgeText, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 24),

              // 4. BOOK REQUESTS SECTION (EXACTLY 2 REQUESTS PREVIEW)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF6B00).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.accentOrange(context), size: 18),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Book Requests',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/book-requests'),
                    icon: Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                    label: Icon(Icons.arrow_forward_rounded, size: 14, color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (dash.bookRequestsPreview.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.inbox_rounded, size: 36, color: accent.withValues(alpha: 0.6)),
                      const SizedBox(height: 8),
                      Text('No Pending Requests', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text('New student book requests will appear here.', style: TextStyle(color: subTextColor, fontSize: 12)),
                    ],
                  ),
                )
              else
                ...dash.bookRequestsPreview.map((req) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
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
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        _buildCoverThumbnail(req['cover'] as String? ?? '', req['title'] as String? ?? ''),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req['title'] as String? ?? 'Untitled Book',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(Icons.person_outline_rounded, size: 13, color: subTextColor),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${req['studentName']} ${req['btcId'] != '' ? "(${req['btcId']})" : ""}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: subTextColor, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded, size: 12, color: subTextColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    req['dueDate'] != '' ? 'Due: ${req['dueDate']}' : 'Standard 14 Days Loan',
                                    style: TextStyle(color: subTextColor, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                minimumSize: const Size(64, 28),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => Navigator.pushNamed(context, '/book-requests'),
                              child: const Text('Review', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
