import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sub_admin_user.dart';
import '../providers/users_provider.dart';
import '../theme/app_theme.dart';

class EditSubAdminDialog extends StatefulWidget {
  final SubAdminUser subAdmin;

  const EditSubAdminDialog({super.key, required this.subAdmin});

  static Future<bool?> show(BuildContext context, SubAdminUser subAdmin) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => EditSubAdminDialog(subAdmin: subAdmin),
    );
  }

  @override
  State<EditSubAdminDialog> createState() => _EditSubAdminDialogState();
}

class _EditSubAdminDialogState extends State<EditSubAdminDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  late String _selectedCourse;
  bool _obscurePassword = true;
  bool _isLoading = false;

  final List<String> _courseOptions = [
    'CP08-Computer Technology and IT Infrastructure',
    'CP15-Mechatronics Engineering and Smart Factory',
    'CP01-Tool Engineering and Digital Manufacturing',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.subAdmin.name);
    _usernameController = TextEditingController(
      text: widget.subAdmin.username.isNotEmpty ? widget.subAdmin.username : widget.subAdmin.email,
    );
    _emailController = TextEditingController(text: widget.subAdmin.email);
    _passwordController = TextEditingController(text: widget.subAdmin.password);

    // Match course option or default
    final existingCourse = widget.subAdmin.course;
    final matched = _courseOptions.firstWhere(
      (c) => c.toLowerCase().contains(widget.subAdmin.courseCode.toLowerCase()) || c == existingCourse,
      orElse: () => _courseOptions[0],
    );
    _selectedCourse = matched;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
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
    final duplicate = usersProv.subAdmins.any(
      (s) => s.id != widget.subAdmin.id && s.email.toLowerCase() == rawEmail,
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Another Sub Admin already uses email "$rawEmail"!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await usersProv.updateSubAdmin(
        id: widget.subAdmin.id,
        name: name,
        username: username,
        email: rawEmail,
        password: password,
        course: _selectedCourse,
        branch: widget.subAdmin.branch.isNotEmpty ? widget.subAdmin.branch : 'BTC',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sub Admin "$name" updated successfully!'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update Sub Admin: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final dialogBg = AppTheme.cardSurface(context);
    final elevatedBg = AppTheme.elevatedSurface(context);
    final fieldBg = AppTheme.secondaryBg(context);
    final headingColor = AppTheme.headingText(context);
    final subColor = AppTheme.secondaryText(context);
    final borderColor = AppTheme.borderSubtle(context);
    final accent = AppTheme.accentBlue(context);

    InputDecoration dialogInputDecoration({
      required String hint,
      Widget? suffixIcon,
    }) {
      return InputDecoration(
        filled: true,
        fillColor: fieldBg,
        hintText: hint,
        hintStyle: TextStyle(color: subColor, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
      );
    }

    return Dialog(
      backgroundColor: dialogBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark ? BorderSide(color: borderColor) : BorderSide.none,
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header (Icon + Title + Close Button)
                Row(
                  children: [
                    Icon(Icons.person_outline_rounded, color: accent, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Edit Sub Admin',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: subColor, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: borderColor),
                const SizedBox(height: 16),

                // 2. Blue Info Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? elevatedBg : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDark ? borderColor : const Color(0xFFBFDBFE),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_rounded, color: accent, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Update credentials when a Sub-Admin resigns or a new faculty member takes charge of this department.',
                          style: TextStyle(
                            color: isDark ? headingColor : const Color(0xFF1E40AF),
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Full Name
                Text(
                  'Full Name:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: headingColor),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  style: TextStyle(color: headingColor, fontSize: 14),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter full name' : null,
                  decoration: dialogInputDecoration(hint: 'Enter Full Name'),
                ),
                const SizedBox(height: 16),

                // Username
                Text(
                  'Username:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: headingColor),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _usernameController,
                  style: TextStyle(color: headingColor, fontSize: 14),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter username' : null,
                  decoration: dialogInputDecoration(hint: 'e.g. subadmin_name'),
                ),
                const SizedBox(height: 4),
                Text(
                  'Username identifier for login',
                  style: TextStyle(fontSize: 11, color: subColor),
                ),
                const SizedBox(height: 16),

                // User Email (@nttf.co.in only)
                RichText(
                  text: TextSpan(
                    text: 'User Email (',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: headingColor),
                    children: [
                      TextSpan(
                        text: '@nttf.co.in only',
                        style: TextStyle(color: accent, fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(text: '):'),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  style: TextStyle(color: headingColor, fontSize: 14),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Please enter email';
                    if (!v.trim().toLowerCase().endsWith('@nttf.co.in')) {
                      return 'Must end with @nttf.co.in';
                    }
                    return null;
                  },
                  decoration: dialogInputDecoration(hint: 'e.g. subadmin_name@nttf.co.in'),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    text: 'Must end with ',
                    style: TextStyle(fontSize: 11, color: subColor),
                    children: [
                      TextSpan(
                        text: '@nttf.co.in',
                        style: TextStyle(fontWeight: FontWeight.bold, color: headingColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Assigned Course / Department
                Text(
                  'Assigned Course / Department:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: headingColor),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: _selectedCourse,
                  dropdownColor: elevatedBg,
                  isExpanded: true,
                  decoration: dialogInputDecoration(hint: 'Choose course'),
                  items: _courseOptions.map((c) {
                    return DropdownMenuItem<String>(
                      value: c,
                      child: Text(
                        c,
                        style: TextStyle(fontSize: 13, color: headingColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCourse = val);
                  },
                ),
                const SizedBox(height: 16),

                // Login Password
                Text(
                  'Login Password:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: headingColor),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  style: TextStyle(color: headingColor, fontSize: 14),
                  obscureText: _obscurePassword,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter a password' : null,
                  decoration: dialogInputDecoration(
                    hint: 'Enter Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: subColor,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This password will be used for logging into the Sub Admin portal.',
                  style: TextStyle(fontSize: 11, color: subColor),
                ),
                const SizedBox(height: 24),
                Divider(height: 1, color: borderColor),
                const SizedBox(height: 16),

                // Buttons: [ Cancel ]   [ 💾 Save Changes ]
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: elevatedBg,
                        side: BorderSide(color: borderColor),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: subColor, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _saveChanges,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.save_rounded, size: 18, color: Colors.white),
                      label: Text(
                        _isLoading ? 'Saving...' : 'Save Changes',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

