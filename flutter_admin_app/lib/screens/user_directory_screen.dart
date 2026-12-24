import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/admin_user.dart';
import '../models/sub_admin_user.dart';
import '../models/student_user.dart';
import '../providers/auth_provider.dart';
import '../providers/users_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/floating_ai_button.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/add_sub_admin_dialog.dart';
import '../widgets/edit_sub_admin_dialog.dart';
import 'sub_admin_users_screen.dart';
import 'sub_admin_directory_screen.dart';

class UserDirectoryScreen extends StatefulWidget {
  const UserDirectoryScreen({super.key});

  @override
  State<UserDirectoryScreen> createState() => _UserDirectoryScreenState();
}

class _UserDirectoryScreenState extends State<UserDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedTabIndex = 0; // 0: Admin, 1: Sub Admin, 2: Users

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersProvider = context.watch<UsersProvider>();
    final realAdmins = usersProvider.admins;
    final realSubAdmins = usersProvider.subAdmins;
    final realStudents = usersProvider.students;

    final isDark = AppTheme.isDark(context);
    final bgColor = AppTheme.scaffoldBg(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final searchBg = AppTheme.secondaryBg(context);
    final tabBg = isDark ? AppTheme.secondaryBg(context) : const Color(0xFFF1F5F9);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const CustomAppBar(
        title: 'Users',
        showLogoLeading: false,
      ),
      drawer: const CustomNavDrawer(currentRoute: '/users'),
      floatingActionButton: const FloatingAiButton(),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TITLE: "Users" with icon
            Row(
              children: [
                const Icon(Icons.people_rounded, color: Color(0xFF2563EB), size: 24),
                const SizedBox(width: 10),
                Text(
                  'Users',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Inter',
                  ),
                ),
                const Spacer(),
                Text(
                  _selectedTabIndex == 0
                      ? '${realAdmins.length} Admins'
                      : (_selectedTabIndex == 1
                          ? '${realSubAdmins.length} Sub Admins'
                          : '${realStudents.length} Students'),
                  style: TextStyle(
                    color: subTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. SEGMENTED TABS: [ Admin | Sub Admin | Users ]
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: tabBg,
                borderRadius: BorderRadius.circular(14),
                border: isDark ? Border.all(color: cardBorder) : null,
              ),
              child: Row(
                children: [
                  _buildTabItem(title: 'Admin', count: realAdmins.length, index: 0, isDark: isDark),
                  _buildTabItem(title: 'Sub Admin', count: realSubAdmins.length, index: 1, isDark: isDark),
                  _buildTabItem(title: 'Users', count: realStudents.length, index: 2, isDark: isDark),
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
                controller: _searchController,
                onChanged: (val) => usersProvider.setSearchQuery(val),
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search users by name, email, ID...',
                  hintStyle: TextStyle(color: subTextColor, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: subTextColor, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 18, color: subTextColor),
                          onPressed: () {
                            _searchController.clear();
                            usersProvider.setSearchQuery('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 4. REAL USERS LIST
            if (usersProvider.isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF2563EB)),
                ),
              )
            else if (_selectedTabIndex == 0)
              ..._buildAdminCards(context, realAdmins, isDark)
            else if (_selectedTabIndex == 1) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.person_add_rounded, size: 18),
                    label: const Text('Add Sub Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    onPressed: () => AddSubAdminDialog.show(context),
                  ),
                ),
              ),
              ..._buildSubAdminCards(context, realSubAdmins, isDark),
            ]
            else
              ..._buildStudentCards(context, realStudents, isDark),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem({required String title, required int count, required int index, required bool isDark}) {
    final isSelected = _selectedTabIndex == index;
    final accent = AppTheme.accentBlue(context);
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.secondaryText(context),
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAdminCards(BuildContext context, List<AdminUser> admins, bool isDark) {
    if (admins.isEmpty) {
      return [_buildEmptyBox('No Admins registered in Firestore.', isDark)];
    }
    final auth = context.read<AuthProvider>();
    final currentLoggedInEmail = (auth.currentAdmin?.email ?? '').trim().toLowerCase();

    return admins.map((a) {
      final initials = a.displayName.isNotEmpty
          ? a.displayName.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join('').toUpperCase()
          : 'A';
      final isCurrentLoggedInAdmin = a.email.trim().toLowerCase() == currentLoggedInEmail && currentLoggedInEmail.isNotEmpty;

      return _buildCard(
        context: context,
        initials: initials,
        name: a.displayName,
        role: a.role,
        roleColor: const Color(0xFF2563EB),
        avatarColor: const Color(0xFF2563EB),
        isDark: isDark,
        details: {'Email': a.email, 'Role': a.role, 'Branch': a.branch, 'Phone': a.phone},
        trailing: isCurrentLoggedInAdmin
            ? IconButton(
                icon: const Icon(Icons.visibility_outlined, color: Color(0xFF2563EB), size: 22),
                tooltip: 'Go to Sub Admin Directory',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SubAdminDirectoryScreen()),
                  );
                },
              )
            : const SizedBox(width: 48, height: 48), // Empty: no eyes for other emails!
      );
    }).toList();
  }

  List<Widget> _buildSubAdminCards(BuildContext context, List<SubAdminUser> subs, bool isDark) {
    if (subs.isEmpty) {
      return [_buildEmptyBox('No Sub Admins registered in Firestore.', isDark)];
    }
    final usersProv = context.read<UsersProvider>();
    return subs.map((s) {
      final name = s.name.isNotEmpty ? s.name : (s.username.isNotEmpty ? s.username : 'Sub Admin');
      final initials = name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join('').toUpperCase();
      return _buildCard(
        context: context,
        initials: initials,
        name: name,
        role: 'Sub Admin (${s.courseCode})',
        roleColor: const Color(0xFFFF8A00),
        avatarColor: const Color(0xFFFF8A00),
        isDark: isDark,
        details: {'Email': s.email, 'Course': s.courseCode, 'Branch': s.branch, 'Username': s.username},
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.visibility_outlined, color: Color(0xFF2563EB), size: 20),
              tooltip: 'View Students',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SubAdminUsersScreen(subAdmin: s)),
                );
              },
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: AppTheme.secondaryText(context), size: 20),
              color: isDark ? AppTheme.elevatedSurface(context) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              onSelected: (val) async {
                if (val == 'edit') {
                  await EditSubAdminDialog.show(context, s);
                } else if (val == 'delete') {
                  final confirm = await ConfirmDialog.show(
                    context,
                    title: 'Delete Sub Admin?',
                    message: 'Permanently delete Sub Admin "${s.name}"?\n\nThis will remove their login access to the portal.',
                  );
                  if (confirm) {
                    await usersProv.deleteSubAdmin(s);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${s.name} deleted successfully!'),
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
                      Icon(Icons.edit_outlined, color: Color(0xFF2563EB), size: 18),
                      SizedBox(width: 10),
                      Text('Edit Sub Admin', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 18),
                      SizedBox(width: 10),
                      Text('Delete Sub Admin', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFEF4444))),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildStudentCards(BuildContext context, List<StudentUser> students, bool isDark) {
    if (students.isEmpty) {
      return [_buildEmptyBox('No Students registered in Firestore.', isDark)];
    }
    final usersProv = context.read<UsersProvider>();
    return students.map((s) {
      final initials = s.name.isNotEmpty
          ? s.name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join('').toUpperCase()
          : 'S';
      return _buildCard(
        context: context,
        initials: initials,
        name: s.name,
        role: 'Student • ${s.courseCode}',
        roleColor: const Color(0xFF10B981),
        avatarColor: const Color(0xFF10B981),
        isDark: isDark,
        details: {'Email': s.email, 'Course': s.courseCode, 'BTC ID': s.btcId, 'Branch': s.branch, 'Added By': s.subAdminName},
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.visibility_outlined, color: Color(0xFF2563EB), size: 20),
              tooltip: 'View Details',
              onPressed: () => _showUserDetails(context, s.name, 'Student • ${s.courseCode}', {
                'Email': s.email,
                'Course': s.courseCode,
                'BTC ID': s.btcId,
                'Branch': s.branch,
                'Added By': s.subAdminName,
              }, isDark),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
              tooltip: 'Delete Student',
              onPressed: () async {
                final confirm = await ConfirmDialog.show(
                  context,
                  title: 'Delete Student?',
                  message: 'Are you sure you want to delete student "${s.name}" (${s.btcId})?',
                );
                if (confirm) {
                  await usersProv.deleteStudent(s);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Student "${s.name}" deleted successfully!'),
                        backgroundColor: const Color(0xFF10B981),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildCard({
    required BuildContext context,
    required String initials,
    required String name,
    required String role,
    required Color roleColor,
    required Color avatarColor,
    required bool isDark,
    required Map<String, String> details,
    Widget? trailing,
  }) {
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = isDark ? AppTheme.borderSubtle(context) : const Color(0xFFF1F5F9);
    final textColor = AppTheme.headingText(context);

    return InkWell(
      onTap: () => _showUserDetails(context, name, role, details, isDark),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cardBorder, width: 1.0),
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
            CircleAvatar(
              radius: 20,
              backgroundColor: avatarColor,
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      role,
                      style: TextStyle(
                        color: roleColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                IconButton(
                  icon: const Icon(Icons.visibility_outlined, color: Color(0xFF2563EB), size: 20),
                  onPressed: () => _showUserDetails(context, name, role, details, isDark),
                ),
          ],
        ),
      ),
    );
  }

  void _showUserDetails(BuildContext context, String name, String role, Map<String, String> details, bool isDark) {
    final sheetBg = AppTheme.cardSurface(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final borderColor = AppTheme.borderSubtle(context);
    final accent = AppTheme.accentBlue(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: isDark ? Border(top: BorderSide(color: borderColor)) : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(name, style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(role, style: TextStyle(color: accent, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ...details.entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: Text(e.key, style: TextStyle(color: subTextColor, fontSize: 13, fontWeight: FontWeight.w500)),
                  ),
                  Expanded(
                    child: Text(e.value.isNotEmpty ? e.value : '—', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyBox(String message, bool isDark) {
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final subTextColor = AppTheme.secondaryText(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.person_off_rounded, color: subTextColor, size: 36),
          const SizedBox(height: 10),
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
}
