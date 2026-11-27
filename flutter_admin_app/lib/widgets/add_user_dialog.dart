import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sub_admin_user.dart';
import '../providers/users_provider.dart';

class AddUserDialog extends StatefulWidget {
  final SubAdminUser subAdmin;

  const AddUserDialog({super.key, required this.subAdmin});

  static Future<bool?> show(BuildContext context, SubAdminUser subAdmin) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AddUserDialog(subAdmin: subAdmin),
    );
  }

  @override
  State<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  int _selectedTab = 0; // 0: Single User, 1: Bulk Add
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _btcIdController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  // Bulk Add state
  List<Map<String, String>> _parsedBulkUsers = [];
  String? _selectedFileName;

  @override
  void dispose() {
    _nameController.dispose();
    _btcIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String get _courseDisplay {
    final c = widget.subAdmin.course;
    if (c.contains('-')) return c;
    final code = widget.subAdmin.courseCode.isNotEmpty ? widget.subAdmin.courseCode : 'CP08';
    if (code == 'CP08') return 'CP08-Computer Technology and IT Infrastructure';
    if (code == 'CP15') return 'CP15-Mechatronics Engineering and Smart Factory';
    if (code == 'CP01') return 'CP01-Tool Engineering and Digital Manufacturing';
    return '$code - $c';
  }

  String get _courseCode {
    if (widget.subAdmin.courseCode.isNotEmpty) return widget.subAdmin.courseCode;
    if (widget.subAdmin.course.contains('-')) {
      return widget.subAdmin.course.split('-')[0].trim();
    }
    return 'CP08';
  }

  Future<void> _submitSingleUser() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    var btcId = _btcIdController.text.trim().toUpperCase();
    final password = _passwordController.text.trim();

    // Check duplicate in UsersProvider
    final usersProv = context.read<UsersProvider>();
    final isDuplicate = usersProv.students.any((s) =>
        s.btcId.toUpperCase() == btcId ||
        s.email.toLowerCase() == '$btcId@nttf.co.in'.toLowerCase());

    if (isDuplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('A student with BTC ID "$btcId" already exists!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = '$btcId@nttf.co.in'.toLowerCase();
      await usersProv.addStudent(
        name: name,
        btcId: btcId,
        email: email,
        password: password,
        course: _courseDisplay,
        subAdminId: widget.subAdmin.id,
        subAdminName: widget.subAdmin.name,
        branch: widget.subAdmin.branch.isNotEmpty ? widget.subAdmin.branch : 'BTC',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Student "$name" added successfully!'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add user: $e'),
            backgroundColor: Colors.red,
          ),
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

      final List<Map<String, String>> users = [];
      bool isHeader = true;

      for (var rawLine in lines) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;

        // Skip header if contains "name" or "btc"
        if (isHeader) {
          isHeader = false;
          if (line.toLowerCase().contains('name') || line.toLowerCase().contains('btc')) {
            continue;
          }
        }

        final parts = line.split(RegExp(r'[,;\t]'));
        if (parts.length >= 2) {
          final sName = parts[0].trim();
          final sBtc = parts[1].trim().toUpperCase();
          final sPass = parts.length > 2 && parts[2].trim().isNotEmpty ? parts[2].trim() : 'nttf1234';

          if (sName.isNotEmpty && sBtc.isNotEmpty) {
            users.add({
              'name': sName,
              'btcId': sBtc,
              'password': sPass,
            });
          }
        }
      }

      setState(() {
        _selectedFileName = files.first.name;
        _parsedBulkUsers = users;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error reading file: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _importBulkUsers() async {
    if (_parsedBulkUsers.isEmpty) return;

    setState(() => _isLoading = true);
    final usersProv = context.read<UsersProvider>();
    int successCount = 0;

    for (var u in _parsedBulkUsers) {
      try {
        final btcId = u['btcId']!;
        final email = '$btcId@nttf.co.in'.toLowerCase();
        await usersProv.addStudent(
          name: u['name']!,
          btcId: btcId,
          email: email,
          password: u['password'] ?? 'nttf1234',
          course: _courseDisplay,
          subAdminId: widget.subAdmin.id,
          subAdminName: widget.subAdmin.name,
          branch: widget.subAdmin.branch.isNotEmpty ? widget.subAdmin.branch : 'BTC',
        );
        successCount++;
      } catch (_) {}
    }

    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully imported $successCount students!'),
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
              // 1. Header (Icon + Title + Badge + Close Button)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.person_add_rounded, color: Color(0xFF2563EB), size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text(
                          'Add User for ',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            widget.subAdmin.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            border: Border.all(color: const Color(0xFFBAE6FD)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _courseCode,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0369A1),
                            ),
                          ),
                        ),
                      ],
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

              // 2. Tabs: [ Single User ]  [ Bulk Add (Excel / CSV) ]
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
                        'Single User',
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
                      // Student Name
                      const Text(
                        'Student Name:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameController,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Please enter student name' : null,
                        decoration: InputDecoration(
                          hintText: 'Enter Student Name',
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

                      // BTC ID
                      const Text(
                        'BTC ID:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _btcIdController,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Please enter student BTC ID' : null,
                        decoration: InputDecoration(
                          hintText: 'Enter BTC ID',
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

                      // Course (Fixed)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Course (Fixed):',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _courseCode,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _courseDisplay,
                                style: const TextStyle(
                                  color: Color(0xFF1E293B),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const Icon(Icons.lock_rounded, color: Color(0xFF64748B), size: 16),
                          ],
                        ),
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

                      // Submit Button
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _submitSingleUser,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.check, size: 18, color: Colors.white),
                          label: Text(
                            _isLoading ? 'Adding...' : 'Add User',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                // Bulk Add Form
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_rounded, color: Color(0xFF1E40AF), size: 18),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Columns: Name, BTC ID, Password',
                              style: TextStyle(color: Color(0xFF1E40AF), fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // File Selector Box
                    InkWell(
                      onTap: _pickBulkFile,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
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

                    if (_parsedBulkUsers.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Found ${_parsedBulkUsers.length} students to import:',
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
                          itemCount: _parsedBulkUsers.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final u = _parsedBulkUsers[i];
                            return ListTile(
                              dense: true,
                              title: Text(u['name'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              subtitle: Text('BTC ID: ${u['btcId']}', style: const TextStyle(fontSize: 11)),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _importBulkUsers,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            _isLoading ? 'Importing...' : 'Import ${_parsedBulkUsers.length} Students',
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
