import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/books_provider.dart';
import '../theme/app_theme.dart';

class AddEditBookScreen extends StatefulWidget {
  final Book? book;

  const AddEditBookScreen({super.key, this.book});

  @override
  State<AddEditBookScreen> createState() => _AddEditBookScreenState();
}

class _AddEditBookScreenState extends State<AddEditBookScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _descController = TextEditingController();

  int _quantity = 1;
  String _coverBase64 = '';
  Uint8List? _pickedImageBytes;
  bool _isSaving = false;

  bool get isEditing => widget.book != null;

  @override
  void initState() {
    super.initState();
    if (widget.book != null) {
      final b = widget.book!;
      _titleController.text = b.title;
      _authorController.text = b.author;
      _descController.text = b.description;
      _quantity = b.quantity;
      _coverBase64 = b.coverImageBase64;
      if (_coverBase64.isNotEmpty) {
        try {
          final clean = _coverBase64.contains(',') ? _coverBase64.split(',')[1] : _coverBase64;
          _pickedImageBytes = base64Decode(clean);
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 800,
        imageQuality: 75,
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final base64String = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() {
          _pickedImageBytes = bytes;
          _coverBase64 = base64String;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e'), backgroundColor: AppConstants.statusRed),
      );
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final booksProvider = context.read<BooksProvider>();
    final auth = context.read<AuthProvider>();
    final adminName = auth.currentAdmin?.displayName ?? 'Admin';
    final branch = auth.currentAdmin?.branch ?? 'BTC';

    try {
      if (isEditing) {
        final updated = widget.book!.copyWith(
          title: _titleController.text.trim(),
          author: _authorController.text.trim(),
          description: _descController.text.trim(),
          qty: _quantity,
          status: _quantity > 0 ? 'Available' : 'Issued',
          coverImageBase64: _coverBase64,
        );
        await booksProvider.updateBook(updated);
      } else {
        await booksProvider.addBook(
          title: _titleController.text,
          author: _authorController.text,
          description: _descController.text,
          quantity: _quantity,
          coverImageBase64: _coverBase64,
          branch: branch,
          adminName: adminName,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEditing ? 'Book updated successfully!' : 'Book added successfully!'),
          backgroundColor: AppConstants.statusGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppConstants.statusRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final surfaceColor = AppTheme.cardSurface(context);
    final borderColor = AppTheme.borderSubtle(context);
    final headingColor = AppTheme.headingText(context);
    final subColor = AppTheme.secondaryText(context);
    final accent = AppTheme.accentBlue(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Book' : 'Add New Book',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cover Image Upload Box
              Center(
                child: GestureDetector(
                  onTap: () => _showImageSourceDialog(),
                  child: Container(
                    width: 140,
                    height: 190,
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark ? borderColor : accent.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: _pickedImageBytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _pickedImageBytes = null;
                                      _coverBase64 = '';
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.add_a_photo_rounded, color: accent, size: 28),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Upload Cover',
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Max 700 KB',
                                style: TextStyle(color: subColor, fontSize: 10),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Title Field
              Text(
                'Book Title *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: headingColor),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                style: TextStyle(color: headingColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Enter complete book title',
                  prefixIcon: Icon(Icons.title_rounded, color: subColor, size: 20),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
              ),
              const SizedBox(height: 16),

              // Author Field
              Text(
                'Author Name *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: headingColor),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _authorController,
                style: TextStyle(color: headingColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Enter author full name',
                  prefixIcon: Icon(Icons.person_outline_rounded, color: subColor, size: 20),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Author is required' : null,
              ),
              const SizedBox(height: 16),

              // Quantity Selector
              Text(
                'Quantity (Copies) *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: headingColor),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? AppConstants.darkBgSecondary : surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, color: subColor, size: 20),
                    const SizedBox(width: 12),
                    Text('Available Stock', style: TextStyle(fontSize: 14, color: headingColor)),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.remove_circle_outline, color: accent),
                      onPressed: () {
                        if (_quantity > 1) setState(() => _quantity--);
                      },
                    ),
                    Text(
                      '$_quantity',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: headingColor),
                    ),
                    IconButton(
                      icon: Icon(Icons.add_circle_outline, color: accent),
                      onPressed: () => setState(() => _quantity++),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Description Field
              Text(
                'Description',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: headingColor),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descController,
                style: TextStyle(color: headingColor, fontSize: 14),
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Write a brief description or syllabus summary of the book...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 32),

              // Submit Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSaving ? null : _handleSave,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(isEditing ? Icons.check_circle_rounded : Icons.add_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            isEditing ? 'Update Book' : 'Add Book to Catalog',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select Cover Photo',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppTheme.headingText(ctx),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: AppTheme.accentBlue(ctx)),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: AppTheme.accentOrange(ctx)),
                title: const Text('Take a Photo with Camera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
