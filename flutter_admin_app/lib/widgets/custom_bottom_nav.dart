import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'user_avatar.dart';

class CustomBottomNav extends StatelessWidget {
  final int currentIndex;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = auth.currentAdmin;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final navBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final navBorder = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final inactiveColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(color: navBorder, width: 1.2),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(context, index: 0, icon: Icons.home_rounded, label: 'Home', route: '/dashboard', inactiveColor: inactiveColor),
              _buildNavItem(context, index: 1, icon: Icons.menu_book_rounded, label: 'Books', route: '/books', inactiveColor: inactiveColor),
              _buildNavItem(context, index: 2, icon: Icons.people_rounded, label: 'Users', route: '/users', inactiveColor: inactiveColor),
              _buildNavItem(context, index: 3, icon: Icons.folder_rounded, label: 'Files', route: '/master-files', inactiveColor: inactiveColor),
              _buildProfileNavItem(
                context,
                index: 4,
                label: 'Profile',
                route: '/profile',
                photoUrl: admin?.photoURL,
                displayName: admin?.displayName ?? 'Admin',
                inactiveColor: inactiveColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
    required String route,
    required Color inactiveColor,
  }) {
    final isSelected = currentIndex == index;
    const activeColor = Color(0xFF2563EB);

    return InkWell(
      onTap: () {
        if (!isSelected) {
          Navigator.pushReplacementNamed(context, route);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 23,
              color: isSelected ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileNavItem(
    BuildContext context, {
    required int index,
    required String label,
    required String route,
    required String? photoUrl,
    required String displayName,
    required Color inactiveColor,
  }) {
    final isSelected = currentIndex == index;
    const activeColor = Color(0xFF2563EB);

    return InkWell(
      onTap: () {
        if (!isSelected) {
          Navigator.pushReplacementNamed(context, route);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(
              photoUrl: photoUrl,
              displayName: displayName,
              radius: 12,
              showBorder: isSelected,
              borderColor: activeColor,
              borderWidth: 2,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
