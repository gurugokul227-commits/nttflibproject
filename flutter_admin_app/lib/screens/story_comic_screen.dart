import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../models/story_comic_book.dart';
import '../providers/auth_provider.dart';
import '../providers/story_comic_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/custom_nav_drawer.dart';
import '../widgets/confirm_dialog.dart';
import 'pdf_preview_screen.dart';

class StoryComicScreen extends StatelessWidget {
  const StoryComicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storyProvider = context.watch<StoryComicProvider>();
    final storiesList = storyProvider.stories;

    final isDark = AppTheme.isDark(context);
    final bgColor = AppTheme.scaffoldBg(context);
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: CustomAppBar(
        title: 'Story & Comic Books',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppConstants.royalBlue),
            tooltip: 'Add Story/Comic',
            onPressed: () => openAddStoryDialog(context),
          ),
        ],
      ),
      drawer: const CustomNavDrawer(currentRoute: '/story-comics'),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppConstants.accentOrange,
        icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
        label: const Text('Add Story', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => openAddStoryDialog(context),
      ),
      body: Column(
        children: [
          // Filter Header
          Container(
            color: cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                TextField(
                  onChanged: (val) => storyProvider.setSearchQuery(val),
                  style: TextStyle(color: textColor, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search story or comic title...',
                    hintStyle: TextStyle(color: subTextColor, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, color: subTextColor),
                    suffixIcon: storyProvider.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, size: 18, color: subTextColor),
                            onPressed: () => storyProvider.setSearchQuery(''),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 12),
                // Segmented Pill Toggle matching Image 1
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? AppConstants.darkBgSecondary : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildSegmentPill(
                            context: context,
                            label: 'Books',
                            isSelected: storyProvider.selectedCategory != 'Comic Book',
                            onTap: () => storyProvider.setCategory('Story Book'),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 4),
                          _buildSegmentPill(
                            context: context,
                            label: 'Comic',
                            isSelected: storyProvider.selectedCategory == 'Comic Book',
                            onTap: () => storyProvider.setCategory('Comic Book'),
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${storiesList.length} total',
                      style: TextStyle(color: subTextColor, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Stories & Comics Responsive Card Grid
          Expanded(
            child: storyProvider.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppConstants.royalBlue))
                : storiesList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.auto_stories_outlined, size: 54, color: subTextColor.withValues(alpha: 0.5)),
                            const SizedBox(height: 12),
                            Text(
                              'No story or comic books found',
                              style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap "+ Add Story" to upload a PDF comic',
                              style: TextStyle(color: subTextColor, fontSize: 13),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (ctx, constraints) {
                          final crossAxisCount = constraints.maxWidth > 700 ? 4 : (constraints.maxWidth > 500 ? 3 : 2);
                          return GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              childAspectRatio: 0.72,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                            ),
                            itemCount: storiesList.length,
                            itemBuilder: (ctx, i) {
                              final story = storiesList[i];
                              return _buildStoryGridCard(context, story, storyProvider);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentPill({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final accent = AppTheme.accentBlue(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected && !isDark
              ? [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : (isDark ? AppConstants.darkTextSecondary : const Color(0xFF475569)),
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildStoryGridCard(BuildContext context, StoryComicBook story, StoryComicProvider provider) {
    final isDark = AppTheme.isDark(context);
    final cardBg = AppTheme.cardSurface(context);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);

    Widget coverWidget;
    if (story.coverImageBase64.isNotEmpty) {
      try {
        final clean = story.coverImageBase64.contains(',')
            ? story.coverImageBase64.split(',')[1]
            : story.coverImageBase64;
        final bytes = base64Decode(clean);
        coverWidget = Image.memory(
          bytes,
          width: double.infinity,
          height: 130,
          fit: BoxFit.cover,
        );
      } catch (_) {
        coverWidget = _buildFallbackIcon(height: 130);
      }
    } else {
      coverWidget = _buildFallbackIcon(height: 130);
    }

    final isStory = story.category.toLowerCase().contains('story');

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover Image with Badge Overlay
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                child: coverWidget,
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isStory ? const Color(0xFF7C3AED) : const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(
                    isStory ? 'Story' : 'Comic',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                    onPressed: () async {
                      final confirm = await ConfirmDialog.show(
                        context,
                        title: 'Delete Book?',
                        message: 'Permanently remove "${story.title}" and its PDF from storage?',
                      );
                      if (confirm) {
                        await provider.deleteStoryComic(story);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),

          // Title & Action without empty space
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  story.title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  story.fileName,
                  style: TextStyle(color: subTextColor, fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                    label: const Text('Read PDF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      if (story.pdfUrl.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PdfPreviewScreen(title: story.title, pdfUrl: story.pdfUrl),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('No PDF document attached to this book.')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackIcon({double height = 105}) {
    return Container(
      width: double.infinity,
      height: height,
      color: AppConstants.royalBlue.withValues(alpha: 0.08),
      child: const Center(
        child: Icon(Icons.auto_stories_rounded, color: AppConstants.royalBlue, size: 38),
      ),
    );
  }

  static void openAddStoryDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const AddStoryBottomSheet(),
    );
  }
}

class AddStoryBottomSheet extends StatefulWidget {
  const AddStoryBottomSheet({super.key});

  @override
  State<AddStoryBottomSheet> createState() => _AddStoryBottomSheetState();
}

class _AddStoryBottomSheetState extends State<AddStoryBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String _category = 'Story Book';

  Uint8List? _coverBytes;
  String _coverBase64 = '';

  PlatformFile? _pickedPdfFile;
  bool _isUploading = false;

  Future<void> _pickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 800,
      imageQuality: 70,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _coverBytes = bytes;
        _coverBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      });
    }
  }

  Future<void> _pickPdfDocument() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (files.isNotEmpty) {
      setState(() {
        _pickedPdfFile = files.first;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedPdfFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a PDF document!'), backgroundColor: AppConstants.statusRed),
      );
      return;
    }

    setState(() => _isUploading = true);

    final provider = context.read<StoryComicProvider>();
    final auth = context.read<AuthProvider>();
    final adminName = auth.currentAdmin?.displayName ?? 'Admin';
    final branch = auth.currentAdmin?.branch ?? 'BTC';

    try {
      final pdfBytes = await _pickedPdfFile!.xFile.readAsBytes();
      await provider.addStoryComic(
        title: _titleController.text,
        category: _category,
        coverImageBase64: _coverBase64,
        pdfBytes: pdfBytes,
        fileName: _pickedPdfFile!.name,
        branch: branch,
        adminName: adminName,
      );

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_category added successfully!'),
          backgroundColor: AppConstants.statusGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e'), backgroundColor: AppConstants.statusRed),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add Story or Comic Book',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: AppTheme.headingText(context),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: AppTheme.secondaryText(context)),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Title
              TextFormField(
                controller: _titleController,
                style: TextStyle(color: AppTheme.headingText(context), fontSize: 14),
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  hintText: 'Enter comic or story title',
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
              ),
              const SizedBox(height: 14),

              // Category Selector
              DropdownButtonFormField<String>(
                value: _category,
                dropdownColor: AppTheme.elevatedSurface(context),
                decoration: const InputDecoration(labelText: 'Category *'),
                items: const [
                  DropdownMenuItem(value: 'Story Book', child: Text('Story Book')),
                  DropdownMenuItem(value: 'Comic Book', child: Text('Comic Book')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _category = val);
                },
              ),
              const SizedBox(height: 14),

              // Cover Image Picker
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_back_rounded),
                label: Text(_coverBytes != null ? 'Cover Selected ✅' : 'Pick Cover Image'),
                onPressed: _pickCoverImage,
              ),
              const SizedBox(height: 10),

              // PDF Document Picker
              OutlinedButton.icon(
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(_pickedPdfFile != null ? 'PDF: ${_pickedPdfFile!.name} ✅' : 'Select PDF Document *'),
                onPressed: _pickPdfDocument,
              ),
              const SizedBox(height: 24),

              // Submit Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.accentOrange,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _isUploading ? null : _submit,
                child: _isUploading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Uploading to Supabase...', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      )
                    : const Text('Upload & Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
