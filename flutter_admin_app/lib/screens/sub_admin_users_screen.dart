import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sub_admin_user.dart';
import '../models/student_user.dart';
import '../providers/users_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_user_dialog.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/custom_app_bar.dart';

class SubAdminUsersScreen extends StatefulWidget {
  final SubAdminUser subAdmin;

  const SubAdminUsersScreen({super.key, required this.subAdmin});

  @override
  State<SubAdminUsersScreen> createState() => _SubAdminUsersScreenState();
}

class _SubAdminUsersScreenState extends State<SubAdminUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersProv = context.watch<UsersProvider>();
    final isDark = AppTheme.isDark(context);
    final bgColor = AppTheme.scaffoldBg(context);
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);

    final subAdminId = widget.subAdmin.id;
    final subAdminCourseCode = widget.subAdmin.courseCode.toUpperCase();

    // Filter students for this Sub Admin
    final subStudents = usersProv.students.where((u) {
      final matchesSubAdmin = (subAdminId.isNotEmpty && u.subAdminId == subAdminId) ||
          (subAdminCourseCode.isNotEmpty && u.courseCode.toUpperCase() == subAdminCourseCode);
      final matchesQuery = _searchQuery.isEmpty ||
          u.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.btcId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          u.email.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesSubAdmin && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: CustomAppBar(
        title: '${widget.subAdmin.name} - Users',
        showLogoLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF2563EB),
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text(
          'Add User',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () async {
          await AddUserDialog.show(context, widget.subAdmin);
        },
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sub Admin Banner Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorder),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: accent.withValues(alpha: 0.14),
                    child: Text(
                      widget.subAdmin.name.isNotEmpty ? widget.subAdmin.name[0].toUpperCase() : 'S',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.subAdmin.name,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subAdmin.email,
                          style: TextStyle(color: subTextColor, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.elevatedSurface(context) : const Color(0xFFE0F2FE),
                            border: Border.all(
                              color: isDark ? cardBorder : const Color(0xFFBAE6FD),
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.subAdmin.course,
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Add User Button Bar (Image 1 Style)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await AddUserDialog.show(context, widget.subAdmin);
                },
                icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 20),
                label: Text(
                  '+ Add User for ${widget.subAdmin.name} [${widget.subAdmin.courseCode}]',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Search Bar
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cardBorder),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search student by name, BTC ID...',
                  hintStyle: TextStyle(color: subTextColor, fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, color: subTextColor, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 18, color: subTextColor),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Section Title
            Row(
              children: [
                Icon(Icons.groups_rounded, color: accent, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Students Enrolled (${subStudents.length})',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Students List
            if (subStudents.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      Icon(Icons.person_off_rounded, size: 48, color: subTextColor.withValues(alpha: 0.5)),
                      const SizedBox(height: 12),
                      Text(
                        'No students found under this department.',
                        style: TextStyle(color: subTextColor, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => AddUserDialog.show(context, widget.subAdmin),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add First Student'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: subStudents.length,
                itemBuilder: (ctx, i) {
                  final student = subStudents[i];
                  return _buildStudentCard(context, student, usersProv, isDark, cardBg, cardBorder, textColor, subTextColor);
                },
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentCard(
    BuildContext context,
    StudentUser student,
    UsersProvider usersProv,
    bool isDark,
    Color cardBg,
    Color cardBorder,
    Color textColor,
    Color subTextColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.12),
            child: Text(
              student.name.isNotEmpty ? student.name[0].toUpperCase() : 'S',
              style: const TextStyle(
                color: Color(0xFF10B981),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        student.btcId,
                        style: const TextStyle(
                          color: Color(0xFF10B981),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        student.email,
                        style: TextStyle(color: subTextColor, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
            tooltip: 'Delete Student',
            onPressed: () async {
              final confirm = await ConfirmDialog.show(
                context,
                title: 'Delete Student?',
                message: 'Are you sure you want to delete student "${student.name}" (${student.btcId})?',
              );
              if (confirm) {
                await usersProv.deleteStudent(student);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Student "${student.name}" deleted successfully!'),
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
  }
}
