import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../services/app_lock_controller.dart';
import '../services/pwa_service.dart';
import '../theme/app_theme.dart';
import 'user_avatar.dart';

class CustomNavDrawer extends StatelessWidget {
  final String currentRoute;

  const CustomNavDrawer({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = auth.currentAdmin;
    final lang = context.watch<LanguageProvider>();
    final isDark = AppTheme.isDark(context);
    final drawerBg = isDark ? AppConstants.darkBgSecondary : Colors.white;
    final dividerColor = isDark ? AppConstants.darkBorder : const Color(0xFFF1F5F9);
    final accent = AppTheme.accentBlue(context);

    return Drawer(
      backgroundColor: drawerBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Admin Profile Header Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              decoration: BoxDecoration(
                color: isDark ? AppConstants.darkCard : AppConstants.royalBlue,
                border: isDark
                    ? const Border(bottom: BorderSide(color: AppConstants.darkBorder))
                    : null,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppConstants.accentOrange, width: 2),
                        ),
                        child: UserAvatar(
                          photoUrl: admin?.photoURL,
                          displayName: admin?.displayName ?? 'Admin',
                          radius: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              admin?.displayName ?? 'Admin User',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              admin?.email ?? 'admin@nttf.co.in',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppConstants.accentOrange,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${admin?.role ?? "Admin"} • ${admin?.branch ?? "BTC"}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Navigation Items List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                children: [
                  _buildNavItem(
                    context,
                    icon: Icons.dashboard_rounded,
                    title: lang.t('sidebar_dash', 'Dashboard'),
                    route: '/dashboard',
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.menu_book_rounded,
                    title: lang.t('sidebar_books', 'Books Management'),
                    route: '/books',
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.access_time_rounded,
                    title: lang.t('due_books', 'Due & Overdue Books'),
                    route: '/due-books',
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.chat_bubble_outline_rounded,
                    title: lang.t('book_requests', 'Book Requests'),
                    route: '/book-requests',
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.auto_stories_rounded,
                    title: lang.t('dash_story_books', 'Story & Comic Books'),
                    route: '/story-comics',
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.people_alt_rounded,
                    title: lang.t('sidebar_users', 'User Management'),
                    route: '/users',
                    isDark: isDark,
                  ),
                  _buildNavExpansion(
                    context,
                    icon: Icons.folder_copy_rounded,
                    title: lang.t('sidebar_master', 'Master Files'),
                    isDark: isDark,
                    isCurrentParent: currentRoute.startsWith('/master-files') ||
                        currentRoute == '/cp08' ||
                        currentRoute == '/cp01' ||
                        currentRoute == '/cp15',
                    children: [
                      _buildSubNavItem(context, 'Overview & Hub', '/master-files', isDark),
                      _buildSubNavItem(context, 'CP08 - Computer Engg.', '/cp08', isDark),
                      _buildSubNavItem(context, 'CP01 - Tool Engg.', '/cp01', isDark),
                      _buildSubNavItem(context, 'CP15 - Mechatronics', '/cp15', isDark),
                    ],
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.smart_toy_rounded,
                    title: 'Library AI Assistant',
                    route: '/ai-assistant',
                    isDark: isDark,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppConstants.accentOrange,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'AI',
                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  Divider(height: 20, color: dividerColor),
                  _buildNavItem(
                    context,
                    icon: Icons.account_circle_rounded,
                    title: lang.t('my_profile_title', 'Admin Profile'),
                    route: '/profile',
                    isDark: isDark,
                  ),
                  _buildNavItem(
                    context,
                    icon: Icons.settings_rounded,
                    title: lang.t('sidebar_settings', 'Settings'),
                    route: '/settings',
                    isDark: isDark,
                  ),
                  if (kIsWeb)
                    ListenableBuilder(
                      listenable: PwaService.instance,
                      builder: (ctx, _) {
                        final pwa = PwaService.instance;
                        if (!pwa.canInstall || pwa.isStandalone) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ListTile(
                            dense: true,
                            leading: Icon(Icons.install_mobile_rounded, color: accent, size: 22),
                            title: Text(
                              'Install BookSphere App',
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            onTap: () async {
                              Navigator.pop(ctx);
                              await pwa.promptInstall();
                            },
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

            // Sign Out Button at bottom
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                tileColor: AppConstants.statusRed.withValues(alpha: 0.08),
                leading: const Icon(Icons.logout_rounded, color: AppConstants.statusRed),
                title: Text(
                  lang.t('header_signout', 'Sign Out'),
                  style: const TextStyle(
                    color: AppConstants.statusRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                onTap: () async {
                  AppLockController.instance.setUserSessionActive(false);
                  await auth.signOut();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
    required bool isDark,
    Widget? trailing,
  }) {
    final isSelected = currentRoute == route;
    final textColor = isDark ? AppConstants.darkTextPrimary : AppConstants.textDark;
    final unselectedIconColor = isDark ? AppConstants.darkTextSecondary : AppConstants.textMain;
    final accent = AppTheme.accentBlue(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tileColor: isSelected ? accent.withValues(alpha: isDark ? 0.16 : 0.1) : null,
        leading: Icon(
          icon,
          color: isSelected ? accent : unselectedIconColor,
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? accent : textColor,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
        trailing: trailing,
        onTap: () {
          Navigator.pop(context); // Close drawer
          if (!isSelected) {
            Navigator.pushReplacementNamed(context, route);
          }
        },
      ),
    );
  }

  Widget _buildNavExpansion(
    BuildContext context, {
    required IconData icon,
    required String title,
    required bool isCurrentParent,
    required bool isDark,
    required List<Widget> children,
  }) {
    final textColor = isDark ? AppConstants.darkTextPrimary : AppConstants.textDark;
    final unselectedIconColor = isDark ? AppConstants.darkTextSecondary : AppConstants.textMain;
    final accent = AppTheme.accentBlue(context);

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: isCurrentParent,
        dense: true,
        leading: Icon(
          icon,
          color: isCurrentParent ? accent : unselectedIconColor,
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isCurrentParent ? accent : textColor,
            fontWeight: isCurrentParent ? FontWeight.w700 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
        childrenPadding: const EdgeInsets.only(left: 16),
        children: children,
      ),
    );
  }

  Widget _buildSubNavItem(BuildContext context, String title, String route, bool isDark) {
    final isSelected = currentRoute == route;
    final textColor = isDark ? AppConstants.darkTextSecondary : const Color(0xFF475569);
    final accent = AppTheme.accentBlue(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        tileColor: isSelected ? accent.withValues(alpha: isDark ? 0.16 : 0.1) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        leading: Icon(
          Icons.circle,
          size: 8,
          color: isSelected ? accent : (isDark ? AppConstants.darkTextSecondary : AppConstants.textMuted),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? accent : textColor,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
        onTap: () {
          Navigator.pop(context);
          if (!isSelected) {
            Navigator.pushReplacementNamed(context, route);
          }
        },
      ),
    );
  }
}
