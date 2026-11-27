import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../models/sub_admin_user.dart';
import '../providers/users_provider.dart';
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

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Sub Admin Directory',
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_rounded, color: AppConstants.royalBlue),
            tooltip: 'Add Sub Admin',
            onPressed: () => _openAddSubAdminDialog(context),
          ),
        ],
      ),
      drawer: const CustomNavDrawer(currentRoute: '/sub-admins'),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 2),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppConstants.royalBlue,
        icon: const Icon(Icons.shield_rounded, color: Colors.white),
        label: const Text('Add Sub Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _openAddSubAdminDialog(context),
      ),
      body: Column(
        children: [
          // Top Navigation Tabs
          Container(
            color: Colors.white,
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
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              onChanged: (val) => usersProv.setSearchQuery(val),
              decoration: InputDecoration(
                hintText: 'Search sub admin name, email, course...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppConstants.textMuted),
                suffixIcon: usersProv.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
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
                ? const Center(child: CircularProgressIndicator(color: AppConstants.royalBlue))
                : subsList.isEmpty
                    ? const Center(
                        child: Text(
                          'No sub-admins found',
                          style: TextStyle(color: AppConstants.textMuted, fontSize: 14),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppConstants.royalBlue : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : AppConstants.textMain,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSubAdminCard(BuildContext context, SubAdminUser sub, UsersProvider provider) {
    final isPasswordRevealed = _revealedPasswords.contains(sub.id);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9EDF7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppConstants.statusPurple.withOpacity(0.12),
                child: Text(
                  sub.name.isNotEmpty ? sub.name[0].toUpperCase() : 'S',
                  style: const TextStyle(
                    color: AppConstants.statusPurple,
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
                      style: const TextStyle(
                        color: AppConstants.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub.email,
                      style: const TextStyle(color: AppConstants.textMuted, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppConstants.royalBlue.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  sub.courseCode,
                  style: const TextStyle(
                    color: AppConstants.royalBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.visibility_outlined, color: AppConstants.royalBlue, size: 20),
                tooltip: 'View Users',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SubAdminUsersScreen(subAdmin: sub)),
                  );
                },
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: AppConstants.textMuted, size: 20),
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
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, color: AppConstants.royalBlue, size: 18),
                        SizedBox(width: 10),
                        Text('Edit Sub Admin', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, color: AppConstants.statusRed, size: 18),
                        SizedBox(width: 10),
                        Text('Delete Sub Admin', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppConstants.statusRed)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 18),
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 14, color: AppConstants.textMuted),
              const SizedBox(width: 6),
              Text(
                'Password: ${isPasswordRevealed ? sub.password : '••••••••'}',
                style: const TextStyle(
                  color: AppConstants.textMain,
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
                  style: const TextStyle(
                    color: AppConstants.royalBlue,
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
