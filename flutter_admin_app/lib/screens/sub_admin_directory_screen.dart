import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../models/sub_admin_user.dart';
import '../providers/users_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/add_sub_admin_dialog.dart';
import '../widgets/edit_sub_admin_dialog.dart';
import 'sub_admin_users_screen.dart';

class SubAdminDirectoryScreen extends StatefulWidget {
  const SubAdminDirectoryScreen({super.key});

  @override
  State<SubAdminDirectoryScreen> createState() => _SubAdminDirectoryScreenState();
}

class _SubAdminDirectoryScreenState extends State<SubAdminDirectoryScreen> {
  final Set<String> _revealedPasswords = {};

  @override
  Widget build(BuildContext context) {
    final usersProv = context.watch<UsersProvider>();
    final subsList = usersProv.subAdmins;
    final headerBg = AppTheme.secondaryBg(context);
    final headingColor = AppTheme.headingText(context);
    final subColor = AppTheme.secondaryText(context);
    final borderColor = AppTheme.borderSubtle(context);
    final accent = AppTheme.accentBlue(context);

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Sub Admin Directory',
        actions: [
          IconButton(
            icon: Icon(Icons.person_add_rounded, color: accent),
            tooltip: 'Add Sub Admin',
            onPressed: () => _openAddSubAdminDialog(context),
          ),
        ],
      ),
      drawer: const CustomNavDrawer(currentRoute: '/sub-admins'),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 2),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: accent,
        icon: const Icon(Icons.shield_rounded, color: Colors.white),
        label: const Text('Add Sub Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _openAddSubAdminDialog(context),
      ),
      body: Column(
        children: [
          // Top Navigation Tabs
          Container(
            color: headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildNavTab(context, 'Students', false, () => Navigator.pushReplacementNamed(context, '/users')),
                const SizedBox(width: 8),
                _buildNavTab(context, 'Sub Admins', true, () {}),
                const SizedBox(width: 8),
                _buildNavTab(context, 'Admins', false, () => Navigator.pushReplacementNamed(context, '/admins')),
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
              style: TextStyle(color: headingColor, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search sub admin name, email, course...',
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

          // Sub Admins List
          Expanded(
            child: usersProv.isLoading
                ? Center(child: CircularProgressIndicator(color: accent))
                : subsList.isEmpty
                    ? Center(
                        child: Text(
                          'No sub-admins found',
                          style: TextStyle(color: subColor, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: subsList.length,
                        itemBuilder: (ctx, i) {
                          final sub = subsList[i];
                          return _buildSubAdminCard(context, sub, usersProv);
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

  Widget _buildSubAdminCard(BuildContext context, SubAdminUser sub, UsersProvider provider) {
    final isPasswordRevealed = _revealedPasswords.contains(sub.id);
    final isDark = AppTheme.isDark(context);
    final cardBg = AppTheme.cardSurface(context);
    final borderColor = isDark ? AppConstants.darkBorder : const Color(0xFFE9EDF7);
    final headingColor = AppTheme.headingText(context);
    final bodyColor = AppTheme.primaryText(context);
    final subColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);
    final purple = isDark ? const Color(0xFFA78BFA) : AppConstants.statusPurple;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: purple.withValues(alpha: 0.14),
                child: Text(
                  sub.name.isNotEmpty ? sub.name[0].toUpperCase() : 'S',
                  style: TextStyle(
                    color: purple,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.name,
                      style: TextStyle(
                        color: headingColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub.email,
                      style: TextStyle(color: subColor, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  sub.courseCode,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.visibility_outlined, color: accent, size: 20),
                tooltip: 'View Users',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SubAdminUsersScreen(subAdmin: sub)),
                  );
                },
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: subColor, size: 20),
                color: isDark ? AppConstants.darkElevated : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                onSelected: (val) async {
                  if (val == 'edit') {
                    await EditSubAdminDialog.show(context, sub);
                  } else if (val == 'delete') {
                    final confirm = await ConfirmDialog.show(
                      context,
                      title: 'Delete Sub Admin?',
                      message: 'Permanently delete Sub Admin "${sub.name}"?\n\nThis will remove their login access to the portal.',
                    );
                    if (confirm) {
                      await provider.deleteSubAdmin(sub);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${sub.name} deleted successfully!'),
                            backgroundColor: const Color(0xFF10B981),
                          ),
                        );
                      }
                    }
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, color: accent, size: 18),
                        const SizedBox(width: 10),
                        Text(
                          'Edit Sub Admin',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: headingColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, color: AppTheme.errorText(ctx), size: 18),
                        const SizedBox(width: 10),
                        Text(
                          'Delete Sub Admin',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.errorText(ctx),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Divider(height: 18, color: borderColor),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: subColor),
              const SizedBox(width: 6),
              Text(
                'Password: ${isPasswordRevealed ? sub.password : '••••••••'}',
                style: TextStyle(
                  color: bodyColor,
                  fontSize: 12,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (isPasswordRevealed) {
                      _revealedPasswords.remove(sub.id);
                    } else {
                      _revealedPasswords.add(sub.id);
                    }
                  });
                },
                child: Text(
                  isPasswordRevealed ? 'Hide' : 'Reveal',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openAddSubAdminDialog(BuildContext context) {
    AddSubAdminDialog.show(context);
  }
}
