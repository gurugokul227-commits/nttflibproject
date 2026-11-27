import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/users_provider.dart';

class AddSubAdminDialog extends StatefulWidget {
  const AddSubAdminDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AddSubAdminDialog(),
    );
  }

  @override
  State<AddSubAdminDialog> createState() => _AddSubAdminDialogState();
}

class _AddSubAdminDialogState extends State<AddSubAdminDialog> {
  int _selectedTab = 0; // 0: Single Sub Admin, 1: Bulk Add
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedCourse;
  bool _obscurePassword = true;
  bool _isLoading = false;

  final List<String> _courseOptions = [
    'CP08-Computer Technology and IT Infrastructure',
    'CP15-Mechatronics Engineering and Smart Factory',
    'CP01-Tool Engineering and Digital Manufacturing',
  ];

  // Bulk state
  List<Map<String, String>> _parsedBulk = [];
  String? _selectedFileName;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitSingle() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCourse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a course for the Sub Admin.'), backgroundColor: Colors.red),
      );
      return;
    }

    final name = _nameController.text.trim();
    final rawEmail = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text.trim();

    if (!rawEmail.endsWith('@nttf.co.in')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid Email: Only @nttf.co.in email addresses are accepted!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final usersProv = context.read<UsersProvider>();
    final duplicate = usersProv.subAdmins.any((s) => s.email.toLowerCase() == rawEmail);
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('A Sub Admin with email "$rawEmail" already exists!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await usersProv.addSubAdmin(
        name: name,
        email: rawEmail,
        password: password,
        course: _selectedCourse!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sub Admin "$name" added successfully!'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add Sub Admin: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickBulkFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
      );

      if (files.isEmpty) return;

      final bytes = await files.first.xFile.readAsBytes();
      final content = utf8.decode(bytes, allowMalformed: true);
      final lines = const LineSplitter().convert(content);

      final List<Map<String, String>> subs = [];
      bool isHeader = true;

      for (var rawLine in lines) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;

        if (isHeader) {
          isHeader = false;
          if (line.toLowerCase().contains('name') || line.toLowerCase().contains('email')) {
            continue;
          }
        }

        final parts = line.split(RegExp(r'[,;\t]'));
        if (parts.length >= 3) {
          final sName = parts[0].trim();
          final sEmail = parts[1].trim().toLowerCase();
          final sCourse = parts[2].trim();
          final sPass = parts.length > 3 && parts[3].trim().isNotEmpty ? parts[3].trim() : 'nttf@subadmin123';

          if (sName.isNotEmpty && sEmail.endsWith('@nttf.co.in')) {
            subs.add({
              'name': sName,
              'email': sEmail,
              'course': sCourse,
              'password': sPass,
            });
          }
        }
      }

      setState(() {
        _selectedFileName = files.first.name;
        _parsedBulk = subs;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error reading file: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _importBulk() async {
    if (_parsedBulk.isEmpty) return;

    setState(() => _isLoading = true);
    final usersProv = context.read<UsersProvider>();
    int successCount = 0;

    for (var s in _parsedBulk) {
      try {
        await usersProv.addSubAdmin(
          name: s['name']!,
          email: s['email']!,
          password: s['password'] ?? 'nttf@subadmin123',
          course: s['course']!,
        );
        successCount++;
      } catch (_) {}
    }

    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully imported $successCount Sub Admins!'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header (Shield Icon + Title + Close Button)
              Row(
                children: [
                  const Icon(Icons.shield_outlined, color: Color(0xFF2563EB), size: 24),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Add Sub Admin',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF94A3B8), size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 16),

              // 2. Tabs: [ Single Sub Admin ]  [ Bulk Add (Excel / CSV) ]
              Row(
                children: [
                  InkWell(
                    onTap: () => setState(() => _selectedTab = 0),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: _selectedTab == 0 ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: _selectedTab == 0 ? null : Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        'Single Sub Admin',
                        style: TextStyle(
                          color: _selectedTab == 0 ? Colors.white : const Color(0xFF475569),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: () => setState(() => _selectedTab = 1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: _selectedTab == 1 ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: _selectedTab == 1 ? null : Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        'Bulk Add (Excel / CSV)',
                        style: TextStyle(
                          color: _selectedTab == 1 ? Colors.white : const Color(0xFF475569),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Tab Body
              if (_selectedTab == 0)
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Name
                      const Text(
                        'User Name:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameController,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Please enter full name' : null,
                        decoration: InputDecoration(
                          hintText: 'Enter Full Name',
                          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // User Email (@nttf.co.in only)
                      RichText(
                        text: const TextSpan(
                          text: 'User Email (',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                          children: [
                            TextSpan(
                              text: '@nttf.co.in only',
                              style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold),
                            ),
                            TextSpan(text: '):'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _emailController,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Please enter email';
                          if (!v.trim().toLowerCase().endsWith('@nttf.co.in')) {
                            return 'Email must end with @nttf.co.in';
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          hintText: 'e.g. subadmin_name@nttf.co.in',
                          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: const TextSpan(
                          text: 'Email must end with ',
                          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                          children: [
                            TextSpan(
                              text: '@nttf.co.in',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Course
                      const Text(
                        'Course:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: _selectedCourse,
                        hint: const Text(
                          'Choose the Sub Admin Course',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                        ),
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                        items: _courseOptions.map((c) {
                          return DropdownMenuItem<String>(
                            value: c,
                            child: Text(
                              c,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedCourse = val),
                      ),
                      const SizedBox(height: 16),

                      // Password
                      const Text(
                        'Password:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Please enter a password' : null,
                        decoration: InputDecoration(
                          hintText: 'Enter Password',
                          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: const Color(0xFF64748B),
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // OK Button (width 100px)
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 100,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submitSingle,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text(
                                    'OK',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                // Bulk Add
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_rounded, color: Color(0xFF1E40AF), size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Columns: Name, Email (@nttf.co.in), Course, Password',
                              style: TextStyle(color: Color(0xFF1E40AF), fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: _pickBulkFile,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.upload_file_rounded, color: Color(0xFF2563EB), size: 36),
                            const SizedBox(height: 8),
                            Text(
                              _selectedFileName ?? 'Tap to select CSV file',
                              style: TextStyle(
                                color: _selectedFileName != null ? const Color(0xFF1E293B) : const Color(0xFF64748B),
                                fontWeight: _selectedFileName != null ? FontWeight.bold : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Supports comma-separated values (.csv)',
                              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_parsedBulk.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Found ${_parsedBulk.length} Sub Admins to import:',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 150),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _parsedBulk.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final s = _parsedBulk[i];
                            return ListTile(
                              dense: true,
                              title: Text(s['name'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              subtitle: Text('${s['email']} • ${s['course']}', style: const TextStyle(fontSize: 11)),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _importBulk,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            _isLoading ? 'Importing...' : 'Import ${_parsedBulk.length} Sub Admins',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
