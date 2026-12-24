import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../models/admin_user.dart';
import '../providers/auth_provider.dart';
import '../providers/users_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';

class AdminDirectoryScreen extends StatelessWidget {
  const AdminDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final usersProv = context.watch<UsersProvider>();
    final adminsList = usersProv.admins;
    final headerBg = AppTheme.secondaryBg(context);
    final subColor = AppTheme.secondaryText(context);
    final textColor = AppTheme.headingText(context);
    final accent = AppTheme.accentBlue(context);
    final borderColor = AppTheme.borderSubtle(context);

    return Scaffold(
      appBar: const CustomAppBar(title: 'Admin Directory'),
      drawer: const CustomNavDrawer(currentRoute: '/admins'),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 2),
      body: Column(
        children: [
          // Nav Tabs
          Container(
            color: headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildNavTab(context, 'Students', false, () => Navigator.pushReplacementNamed(context, '/users')),
                const SizedBox(width: 8),
                _buildNavTab(context, 'Sub Admins', false, () => Navigator.pushReplacementNamed(context, '/sub-admins')),
                const SizedBox(width: 8),
                _buildNavTab(context, 'Admins', true, () {}),
              ],
            ),
          ),

          // Search Box
          Container(
            decoration: BoxDecoration(
              color: headerBg,
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              onChanged: (val) => usersProv.setSearchQuery(val),
              style: TextStyle(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search administrator by name, email...',
                prefixIcon: Icon(Icons.search_rounded, color: subColor),
                suffixIcon: usersProv.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded, size: 18, color: subColor),
                        onPressed: () => usersProv.setSearchQuery(''),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),

          // Admins List
          Expanded(
            child: usersProv.isLoading
                ? Center(child: CircularProgressIndicator(color: accent))
                : adminsList.isEmpty
                    ? Center(
                        child: Text(
                          'No administrators found',
                          style: TextStyle(color: subColor, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: adminsList.length,
                        itemBuilder: (ctx, i) {
                          final admin = adminsList[i];
                          return _buildAdminCard(context, admin);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavTab(BuildContext context, String title, bool isSelected, VoidCallback onTap) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accentBlue(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? accent
              : (isDark ? AppConstants.darkElevated : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(20),
          border: isDark && !isSelected
              ? Border.all(color: AppConstants.darkBorder)
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.primaryText(context),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildAdminCard(BuildContext context, AdminUser admin) {
    final auth = context.watch<AuthProvider>();
    final currentLoggedInEmail = (auth.currentAdmin?.email ?? '').trim().toLowerCase();
    final isCurrent = admin.email.trim().toLowerCase() == currentLoggedInEmail && currentLoggedInEmail.isNotEmpty;
    final isDark = AppTheme.isDark(context);
    final cardBg = AppTheme.cardSurface(context);
    final borderColor = isDark ? AppConstants.darkBorder : const Color(0xFFE9EDF7);
    final headingColor = AppTheme.headingText(context);
    final subColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);
    final orange = AppTheme.accentOrange(context);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: accent,
            backgroundImage: (admin.photoURL.isNotEmpty && admin.photoURL.startsWith('http'))
                ? NetworkImage(admin.photoURL)
                : null,
            child: admin.photoURL.isEmpty
                ? Text(
                    admin.displayName.isNotEmpty ? admin.displayName[0].toUpperCase() : 'A',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        admin.displayName,
                        style: TextStyle(
                          color: headingColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: orange.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        admin.branch,
                        style: TextStyle(
                          color: orange,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  admin.email,
                  style: TextStyle(color: subColor, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (admin.lastLogin.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded, size: 12, color: subColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Last login: ${admin.lastLogin}',
                          style: TextStyle(color: subColor, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (isCurrent)
            IconButton(
              icon: Icon(Icons.visibility_outlined, color: accent, size: 22),
              tooltip: 'Go to Sub Admin Directory',
              onPressed: () => Navigator.pushNamed(context, '/sub-admins'),
            ),
        ],
      ),
    );
  }
}
