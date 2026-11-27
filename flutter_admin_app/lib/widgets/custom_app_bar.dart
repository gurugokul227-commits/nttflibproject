import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import 'notifications_sheet.dart';
import 'user_avatar.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showDrawerButton;
  final bool showLogoLeading;

  const CustomAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showDrawerButton = true,
    this.showLogoLeading = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = auth.currentAdmin;
    final dash = context.watch<DashboardProvider>();
    final hasUnreadNotifs = dash.unreadNotificationsCount > 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appBarBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final iconColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    return AppBar(
      backgroundColor: appBarBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: showLogoLeading ? 120 : 56,
      leading: showLogoLeading
          ? Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Image.asset(
                'assets/images/LOGO.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Row(
                  children: [
                    Icon(Icons.change_history_rounded, color: AppConstants.accentOrange, size: 22),
                    SizedBox(width: 4),
                    Text(
                      'NTTF',
                      style: TextStyle(
                        color: AppConstants.royalBlue,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : (showDrawerButton
              ? Builder(
                  builder: (ctx) => IconButton(
                    icon: Icon(Icons.menu_rounded, color: iconColor, size: 26),
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                )
              : null),
      title: showLogoLeading
          ? null
          : Text(
              title,
              style: TextStyle(
                color: titleColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Inter',
              ),
            ),
      actions: [
        if (actions != null) ...actions!,

        // Notification Bell Icon with Red Dot (Only when unread notifications exist)
        IconButton(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_rounded, color: Color(0xFF2563EB), size: 24),
              if (hasUnreadNotifs)
                Positioned(
                  right: -1,
                  top: -1,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: appBarBg, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () {
            NotificationsSheet.show(context);
          },
        ),

        // User Profile Avatar with reliable multi-tier image fallback
        Padding(
          padding: const EdgeInsets.only(right: 16, left: 4),
          child: GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, '/profile');
            },
            child: UserAvatar(
              photoUrl: admin?.photoURL,
              displayName: admin?.displayName ?? 'Admin',
              radius: 17,
              showBorder: true,
              borderColor: isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
              borderWidth: 1.5,
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: borderColor,
          height: 1,
        ),
      ),
    );
  }
}
