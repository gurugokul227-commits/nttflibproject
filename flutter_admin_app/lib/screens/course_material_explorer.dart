import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_constants.dart';
import '../models/master_file.dart';
import '../providers/auth_provider.dart';
import '../providers/master_files_provider.dart';
import '../widgets/confirm_dialog.dart';
import 'pdf_preview_screen.dart';

class CourseMaterialExplorer extends StatefulWidget {
  final String courseCode; // 'CP08', 'CP01', 'CP15'
  final String courseTitle;
  final Color themeColor;

  const CourseMaterialExplorer({
    super.key,
    required this.courseCode,
    required this.courseTitle,
    required this.themeColor,
  });

  @override
  State<CourseMaterialExplorer> createState() => _CourseMaterialExplorerState();
}

class _CourseMaterialExplorerState extends State<CourseMaterialExplorer> {
  int _selectedYear = 1;
  int _selectedSemester = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<MasterFilesProvider>();
      prov.setCourse(widget.courseCode);
      prov.setYearAndSemester(_selectedYear, _selectedSemester);
    });
  }

  void _onYearChanged(int year) {
    setState(() {
      _selectedYear = year;
      _selectedSemester = (year - 1) * 2 + 1; // 1->1, 2->3, 3->5
    });
    context.read<MasterFilesProvider>().setYearAndSemester(_selectedYear, _selectedSemester);
  }

  void _onSemesterChanged(int semester) {
    setState(() {
      _selectedSemester = semester;
    });
    context.read<MasterFilesProvider>().setYearAndSemester(_selectedYear, _selectedSemester);
  }

  Future<void> _handleUploadFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'xls', 'xlsx'],
    );

    if (files.isEmpty) return;
    if (!mounted) return;

    final prov = context.read<MasterFilesProvider>();
    final auth = context.read<AuthProvider>();
    final adminName = auth.currentAdmin?.displayName ?? 'Admin';
    final adminEmail = auth.currentAdmin?.email ?? 'admin@nttf.co.in';
    final branch = auth.currentAdmin?.branch ?? 'BTC';

    int successCount = 0;
    int failCount = 0;

    for (var file in files) {
      try {
        final bytes = await file.xFile.readAsBytes();
        final ext = file.extension?.toLowerCase() ?? 'pdf';
        String mime = 'application/pdf';
        if (ext == 'doc' || ext == 'docx') mime = 'application/msword';
        if (ext == 'ppt' || ext == 'pptx') mime = 'application/vnd.ms-powerpoint';
        if (ext == 'xls' || ext == 'xlsx') mime = 'application/vnd.ms-excel';

        await prov.uploadMaterial(
          fileName: file.name,
          fileBytes: bytes,
          mimeType: mime,
          year: _selectedYear,
          semester: _selectedSemester,
          branch: branch,
          adminName: adminName,
          adminEmail: adminEmail,
        );
        successCount++;
      } catch (_) {
        failCount++;
      }
    }

    if (!mounted) return;
    if (failCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ $successCount file(s) uploaded successfully!'),
          backgroundColor: AppConstants.statusGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Uploaded $successCount file(s). Failed $failCount file(s).'),
          backgroundColor: AppConstants.statusYellow,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<MasterFilesProvider>();
    final filesList = prov.files;

    final semA = (_selectedYear - 1) * 2 + 1;
    final semB = semA + 1;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.courseCode} Master Files',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              widget.courseTitle,
              style: const TextStyle(fontSize: 11, color: AppConstants.textMuted),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.themeColor,
        icon: prov.isUploading
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.cloud_upload_rounded, color: Colors.white),
        label: Text(
          prov.isUploading ? 'Uploading...' : 'Upload Files',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: prov.isUploading ? null : _handleUploadFiles,
      ),
      body: Column(
        children: [
          // Year Selection Row
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Academic Year:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.textDark),
                  ),
                  const SizedBox(width: 12),
                  _buildYearChip(1, 'Year 1'),
                  const SizedBox(width: 8),
                  _buildYearChip(2, 'Year 2'),
                  const SizedBox(width: 8),
                  _buildYearChip(3, 'Year 3'),
                ],
              ),
            ),
          ),

          // Semester Tab Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _buildSemesterTab(semA, 'Semester $semA (${prov.countForSem(_selectedYear, semA)})'),
                const SizedBox(width: 10),
                _buildSemesterTab(semB, 'Semester $semB (${prov.countForSem(_selectedYear, semB)})'),
              ],
            ),
          ),

          // Search Box
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextField(
              onChanged: (val) => prov.setSearchQuery(val),
              decoration: InputDecoration(
                hintText: 'Search files in Sem $_selectedSemester...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppConstants.textMuted, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),
          const Divider(height: 1),

          // Files List
          Expanded(
            child: prov.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppConstants.royalBlue))
                : filesList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.folder_open_rounded, size: 54, color: AppConstants.textMuted.withOpacity(0.5)),
                            const SizedBox(height: 12),
                            Text(
                              'No files in Year $_selectedYear, Semester $_selectedSemester',
                              style: const TextStyle(color: AppConstants.textDark, fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap "+ Upload Files" to add PDFs, PPTs, or Word docs',
                              style: TextStyle(color: AppConstants.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: filesList.length,
                        itemBuilder: (ctx, i) {
                          final material = filesList[i];
                          return _buildFileItem(context, material, prov);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearChip(int year, String label) {
    final isSelected = _selectedYear == year;
    return GestureDetector(
      onTap: () => _onYearChanged(year),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? widget.themeColor : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppConstants.textMain,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSemesterTab(int sem, String label) {
    final isSelected = _selectedSemester == sem;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onSemesterChanged(sem),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? widget.themeColor.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? widget.themeColor : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? widget.themeColor : AppConstants.textMain,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileItem(BuildContext context, MasterFile material, MasterFilesProvider prov) {
    IconData iconData = Icons.insert_drive_file_rounded;
    Color iconColor = AppConstants.royalBlue;
    final lowerName = material.fileName.toLowerCase();

    if (lowerName.endsWith('.pdf')) {
      iconData = Icons.picture_as_pdf_rounded;
      iconColor = AppConstants.statusRed;
    } else if (lowerName.endsWith('.ppt') || lowerName.endsWith('.pptx')) {
      iconData = Icons.slideshow_rounded;
      iconColor = AppConstants.accentOrange;
    } else if (lowerName.endsWith('.xls') || lowerName.endsWith('.xlsx')) {
      iconData = Icons.table_chart_rounded;
      iconColor = AppConstants.statusGreen;
    } else if (lowerName.endsWith('.doc') || lowerName.endsWith('.docx')) {
      iconData = Icons.description_rounded;
      iconColor = AppConstants.royalBlue;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE9EDF7)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(iconData, color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  material.fileName,
                  style: const TextStyle(
                    color: AppConstants.textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  'Year ${material.yearNum} • Sem ${material.semesterNum}',
                  style: const TextStyle(color: AppConstants.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.visibility_rounded, color: AppConstants.royalBlue, size: 20),
            tooltip: 'Preview Document',
            onPressed: () {
              if (lowerName.endsWith('.pdf')) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PdfPreviewScreen(title: material.fileName, pdfUrl: material.fileUrl),
                  ),
                );
              } else {
                final uri = Uri.parse(material.fileUrl);
                launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppConstants.statusRed, size: 20),
            tooltip: 'Delete File',
            onPressed: () async {
              final confirm = await ConfirmDialog.show(
                context,
                title: 'Delete Master File?',
                message: 'Permanently remove "${material.fileName}" from Supabase storage and database?',
              );
              if (confirm) {
                await prov.deleteMaterial(material);
              }
            },
          ),
        ],
      ),
    );
  }
}
