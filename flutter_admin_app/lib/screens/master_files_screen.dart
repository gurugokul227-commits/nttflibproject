import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/master_file.dart';
import '../providers/auth_provider.dart';
import '../providers/master_files_provider.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/floating_ai_button.dart';
import 'pdf_preview_screen.dart';

class MasterFilesScreen extends StatefulWidget {
  const MasterFilesScreen({super.key});

  @override
  State<MasterFilesScreen> createState() => _MasterFilesScreenState();
}

class _MasterFilesScreenState extends State<MasterFilesScreen> {
  int _selectedCourseIndex = 0; // 0: CP08, 1: CP01, 2: CP15
  bool _year1Expanded = true;
  bool _year2Expanded = false;
  bool _year3Expanded = false;
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _courses = [
    {
      'code': 'CP08',
      'name': 'Computer Engineering',
      'color': const Color(0xFF2563EB),
    },
    {
      'code': 'CP01',
      'name': 'Tool & Die Making',
      'color': const Color(0xFFFF8A00),
    },
    {
      'code': 'CP15',
      'name': 'Mechatronics & Robotics',
      'color': const Color(0xFF10B981),
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<MasterFilesProvider>();
      prov.setCourse(_courses[_selectedCourseIndex]['code']);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleUpload(String courseCode) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
    );

    if (files.isEmpty) return;
    final file = files.first;
    final bytes = await file.xFile.readAsBytes();

    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final prov = context.read<MasterFilesProvider>();

    try {
      await prov.uploadMaterial(
        fileName: file.name,
        fileBytes: bytes,
        mimeType: 'application/pdf',
        year: 1,
        semester: 1,
        branch: auth.currentAdmin?.branch ?? 'BTC',
        adminName: auth.currentAdmin?.displayName ?? 'Admin',
        adminEmail: auth.currentAdmin?.email ?? '',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File "${file.name}" uploaded successfully!'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openFile(MasterFile file) async {
    if (file.fileUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File URL is not available')),
      );
      return;
    }

    if (file.fileName.toLowerCase().endsWith('.pdf')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfPreviewScreen(
            title: file.fileName,
            pdfUrl: file.fileUrl,
          ),
        ),
      );
    } else {
      final uri = Uri.parse(file.fileUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  Future<void> _confirmDelete(MasterFile file) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Material',
      message: 'Are you sure you want to delete "${file.fileName}"? This cannot be undone.',
      confirmText: 'Delete',
    );

    if (confirmed == true && mounted) {
      final prov = context.read<MasterFilesProvider>();
      final auth = context.read<AuthProvider>();
      await prov.deleteMaterial(
        file,
        adminName: auth.currentAdmin?.displayName ?? 'Admin',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted "${file.fileName}"'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentCourse = _courses[_selectedCourseIndex];
    final courseCode = currentCourse['code'] as String;
    final prov = context.watch<MasterFilesProvider>();

    final query = _searchController.text.trim().toLowerCase();
    final allFiles = prov.files.where((f) {
      if (query.isEmpty) return true;
      return f.fileName.toLowerCase().contains(query);
    }).toList();

    final year1Files = allFiles.where((f) => f.yearNum == 1).toList();
    final year2Files = allFiles.where((f) => f.yearNum == 2).toList();
    final year3Files = allFiles.where((f) => f.yearNum == 3).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B132B) : const Color(0xFFF8FAFC);
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final searchBg = isDark ? const Color(0xFF0F172A) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: const CustomAppBar(
        title: 'Master Files',
        showLogoLeading: false,
      ),
      drawer: const CustomNavDrawer(currentRoute: '/master-files'),
      floatingActionButton: const FloatingAiButton(),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 3),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TITLE: "Master Files" with folder icon
            Row(
              children: [
                const Icon(Icons.folder_rounded, color: Color(0xFF2563EB), size: 24),
                const SizedBox(width: 10),
                Text(
                  'Master Files',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Inter',
                  ),
                ),
                const Spacer(),
                Text(
                  '${allFiles.length} Files',
                  style: TextStyle(
                    color: subTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. SEARCH INPUT
            Container(
              decoration: BoxDecoration(
                color: searchBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search materials by title or course...',
                  hintStyle: TextStyle(color: subTextColor, fontSize: 13),
                  prefixIcon: Icon(Icons.search_rounded, color: subTextColor, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 18, color: subTextColor),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 3. COURSE CODE CARDS: [ CP08 | CP01 | CP15 ]
            Row(
              children: [
                _buildCourseCard(index: 0, code: 'CP08', color: const Color(0xFF2563EB), isDark: isDark),
                const SizedBox(width: 12),
                _buildCourseCard(index: 1, code: 'CP01', color: const Color(0xFFFF8A00), isDark: isDark),
                const SizedBox(width: 12),
                _buildCourseCard(index: 2, code: 'CP15', color: const Color(0xFF10B981), isDark: isDark),
              ],
            ),
            const SizedBox(height: 20),

            // 4. YEAR 1 ACCORDION
            _buildYearAccordion(
              yearNumber: 1,
              isExpanded: _year1Expanded,
              files: year1Files,
              onToggle: () => setState(() => _year1Expanded = !_year1Expanded),
              isDark: isDark,
            ),
            const SizedBox(height: 12),

            // 5. YEAR 2 ACCORDION
            _buildYearAccordion(
              yearNumber: 2,
              isExpanded: _year2Expanded,
              files: year2Files,
              onToggle: () => setState(() => _year2Expanded = !_year2Expanded),
              isDark: isDark,
            ),
            const SizedBox(height: 12),

            // 6. YEAR 3 ACCORDION
            _buildYearAccordion(
              yearNumber: 3,
              isExpanded: _year3Expanded,
              files: year3Files,
              onToggle: () => setState(() => _year3Expanded = !_year3Expanded),
              isDark: isDark,
            ),
            const SizedBox(height: 24),

            // 7. UPLOAD FILE BLUE BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _handleUpload(courseCode),
                icon: const Icon(Icons.file_upload_outlined, size: 20),
                label: Text(
                  'Upload to $courseCode',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseCard({
    required int index,
    required String code,
    required Color color,
    required bool isDark,
  }) {
    final isSelected = _selectedCourseIndex == index;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCourseIndex = index;
          });
          context.read<MasterFilesProvider>().setCourse(code);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? color : cardBorder,
              width: isSelected ? 2.0 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected ? color.withValues(alpha: 0.12) : Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.folder_special_rounded, color: color, size: 26),
              const SizedBox(height: 8),
              Text(
                code,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? color : textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYearAccordion({
    required int yearNumber,
    required bool isExpanded,
    required List<MasterFile> files,
    required VoidCallback onToggle,
    required bool isDark,
  }) {
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final tagBg = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '$yearNumber',
                        style: const TextStyle(
                          color: Color(0xFF2563EB),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Year $yearNumber',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: tagBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${files.length} items',
                      style: TextStyle(fontSize: 11, color: subTextColor, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: subTextColor,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: files.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No materials found for Year $yearNumber',
                        style: TextStyle(color: subTextColor, fontSize: 13),
                      ),
                    )
                  : Column(
                      children: files.map((f) => _buildFileCard(f, isDark)).toList(),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFileCard(MasterFile file, bool isDark) {
    final itemBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final itemBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: itemBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: itemBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFEF4444), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => _openFile(file),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Sem ${file.semesterNum} • ${file.uploadedAt.contains("T") ? file.uploadedAt.split("T")[0] : file.uploadedAt}',
                    style: TextStyle(fontSize: 11, color: subTextColor),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.visibility_rounded, color: Color(0xFF2563EB), size: 18),
            onPressed: () => _openFile(file),
            tooltip: 'View Document',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 18),
            onPressed: () => _confirmDelete(file),
            tooltip: 'Delete Material',
          ),
        ],
      ),
    );
  }
}
