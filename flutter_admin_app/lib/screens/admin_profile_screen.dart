import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../models/admin_user.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/user_avatar.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  void _openEditProfile(BuildContext context, AdminUser admin) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => EditProfileScreen(admin: admin),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = auth.currentAdmin;
    final langProv = context.watch<LanguageProvider>();

    final displayName = admin?.displayName.isNotEmpty == true ? admin!.displayName : 'Guru Gokul Reddy R';
    final email = admin?.email.isNotEmpty == true ? admin!.email : 'guru.gokul.reddy@nttf.ac.in';
    final branch = admin?.branch.isNotEmpty == true ? admin!.branch : 'BTC';
    final phone = admin?.phone.isNotEmpty == true ? admin!.phone : 'Not Provided';
    final memberSince = admin?.memberSince.isNotEmpty == true ? admin!.memberSince : 'Aug 15, 2024';

    String langDisplay = 'English';
    if (langProv.currentLanguage == 'kn') langDisplay = 'ಕನ್ನಡ (Kannada)';
    if (langProv.currentLanguage == 'hi') langDisplay = 'हिन्दी (Hindi)';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0B132B) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final topPadding = MediaQuery.of(context).padding.top;
    final bannerHeight = 210.0 + topPadding;

    return Scaffold(
      backgroundColor: bgColor,
      bottomNavigationBar: const CustomBottomNav(currentIndex: 4),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Cover Banner with Overlaid Controls
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Banner Image
                SizedBox(
                  width: double.infinity,
                  height: bannerHeight,
                  child: Image.asset(
                    'assets/images/Banner(NTTF).png',
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, _, __) => Container(
                      color: AppConstants.royalBlue,
                      child: const Center(
                        child: Icon(Icons.school, color: Colors.white54, size: 48),
                      ),
                    ),
                  ),
                ),

                // Top Left Back Arrow Button
                Positioned(
                  top: topPadding + 10,
                  left: 16,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.arrow_back_rounded, size: 22, color: Color(0xFF1E293B)),
                      onPressed: () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          Navigator.pushNamed(context, '/dashboard');
                        }
                      },
                    ),
                  ),
                ),

                // Top Right Settings Button
                Positioned(
                  top: topPadding + 10,
                  right: 16,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.settings_outlined, size: 21, color: Color(0xFF1E293B)),
                      onPressed: () => Navigator.pushNamed(context, '/settings'),
                    ),
                  ),
                ),

                // Avatar overlapping banner bottom end
                Positioned(
                  bottom: -48,
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: UserAvatar(
                          photoUrl: admin?.photoURL,
                          displayName: displayName,
                          radius: 46,
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () {
                            if (admin != null) _openEditProfile(context, admin);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 58),

            // Profile Info Row (Name, Badge, Email)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          displayName,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF4C1D95) : const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          branch,
                          style: TextStyle(
                            color: isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person, color: Color(0xFF10B981), size: 15),
                      const SizedBox(width: 6),
                      Text(
                        email,
                        style: TextStyle(
                          color: subTextColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Big Blue "Edit Profile" Button
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text(
                        'Edit Profile',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        if (admin != null) {
                          _openEditProfile(context, admin);
                        } else {
                          // Fallback mock admin object
                          _openEditProfile(
                            context,
                            AdminUser(
                              uid: 'temp_admin',
                              displayName: displayName,
                              email: email,
                              branch: branch,
                              phone: phone,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3-Column Stats Card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _buildStatCol(Icons.person_outline_rounded, 'Role', admin?.role ?? 'Admin', isDark),
                            _buildVerticalDivider(isDark),
                            _buildStatCol(Icons.account_balance_outlined, 'Branch', 'NTTF $branch', isDark),
                            _buildVerticalDivider(isDark),
                            _buildStatCol(Icons.calendar_today_outlined, 'Member Since', memberSince, isDark),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Status',
                              style: TextStyle(
                                color: subTextColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF064E3B) : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Active',
                                style: TextStyle(
                                  color: isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Account Information Card
                  _buildSectionCard(
                    title: 'Account Information',
                    icon: Icons.inventory_2_outlined,
                    isDark: isDark,
                    children: [
                      _buildInfoTile(Icons.mail_outline_rounded, 'Email', email, isDark),
                      const SizedBox(height: 10),
                      _buildInfoTile(Icons.phone_outlined, 'Phone', phone, isDark),
                      const SizedBox(height: 10),
                      _buildInfoTile(Icons.translate_rounded, 'Language', langDisplay, isDark),
                      const SizedBox(height: 10),
                      _buildInfoTile(Icons.trending_up_rounded, 'Account Expires', 'N/A', isDark),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Google Account Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildGoogleIcon(),
                            const SizedBox(width: 8),
                            Text(
                              'Google Account',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Signed in with Google',
                              style: TextStyle(
                                color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF166534),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Center(
                          child: Text(
                            'Your account is linked with Google',
                            style: TextStyle(color: subTextColor, fontSize: 11),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 36,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: cardBorder),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Primary Google authentication active.'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            child: Text(
                              'Disconnect',
                              style: TextStyle(color: subTextColor, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCol(IconData icon, String label, String val, bool isDark) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF64748B), size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Text(
            val,
            style: TextStyle(
              color: isDark ? Colors.white : const Color(0xFF1E293B),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider(bool isDark) {
    return Container(height: 32, width: 1, color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    required bool isDark,
  }) {
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF2563EB), size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value, bool isDark) {
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Row(
      children: [
        Icon(icon, color: const Color(0xFF64748B), size: 18),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
            Text(
              value,
              style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoogleIcon() {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFFEA4335),
          fontWeight: FontWeight.w900,
          fontSize: 15,
          fontFamily: 'serif',
        ),
      ),
    );
  }
}

/// EDIT PROFILE SCREEN – Matches Image 3 reference exactly
class EditProfileScreen extends StatefulWidget {
  final AdminUser admin;

  const EditProfileScreen({super.key, required this.admin});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _branchController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  String? _newPhotoBase64;
  Uint8List? _previewBytes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.admin.displayName);
    _branchController = TextEditingController(text: widget.admin.branch.isNotEmpty ? widget.admin.branch : 'BTC');
    _phoneController = TextEditingController(text: widget.admin.phone.isNotEmpty ? widget.admin.phone : '+91 8088400510');
    _emailController = TextEditingController(text: widget.admin.email.isNotEmpty ? widget.admin.email : 'gurugokul227@gmail.com');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _branchController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  ImageProvider? _getExistingAvatarProvider(String photoUrl) {
    final clean = photoUrl.trim();
    if (clean.isEmpty) return null;
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return NetworkImage(clean);
    }
    try {
      String base64Data = clean;
      if (base64Data.contains(',')) {
        base64Data = base64Data.split(',').last.trim();
      }
      return MemoryImage(base64Decode(base64Data));
    } catch (_) {
      return null;
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
                title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(source: ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2563EB)),
                title: const Text('Take a Photo', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(source: ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto({ImageSource source = ImageSource.gallery}) async {
    try {
      final picker = ImagePicker();
      // Constrain image size to 320x320 at 70% quality (compact ~15-30 KB, well within Firestore 1MB limit)
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 70,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();

        // Safety guard: ensure payload is safely below Firestore limit
        if (bytes.length > 600 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Image is too large. Please select a smaller photo.'),
                backgroundColor: AppConstants.statusRed,
              ),
            );
          }
          return;
        }

        final base64String = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() {
          _previewBytes = bytes;
          _newPhotoBase64 = base64String;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e'), backgroundColor: AppConstants.statusRed),
        );
      }
    }
  }

  void _removePhoto() {
    setState(() {
      _previewBytes = null;
      _newPhotoBase64 = '';
    });
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      await context.read<AuthProvider>().updateProfile(
        displayName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        branch: _branchController.text.trim(),
        photoURL: _newPhotoBase64,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: AppConstants.statusGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save error: $e'), backgroundColor: AppConstants.statusRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF1E293B), size: 26),
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded, size: 16),
              label: const Text(
                'Save Changes',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: _isSaving ? null : _saveChanges,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 2 Cards Side by Side (Profile Picture & Banner Image)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card 1: Profile Picture
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.person, color: Color(0xFF2563EB), size: 16),
                              SizedBox(width: 4),
                              Text(
                                'Profile Picture',
                                style: TextStyle(
                                  color: Color(0xFF1E293B),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Avatar with Camera icon
                          Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: const Color(0xFFEFF6FF),
                                backgroundImage: _previewBytes != null
                                    ? MemoryImage(_previewBytes!)
                                    : _getExistingAvatarProvider(widget.admin.photoURL),
                                child: (_previewBytes == null && _getExistingAvatarProvider(widget.admin.photoURL) == null)
                                    ? const Icon(Icons.person, size: 36, color: Color(0xFF94A3B8))
                                    : null,
                              ),
                              GestureDetector(
                                onTap: _showImageSourceDialog,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2563EB),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 10),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Change Photo Button
                          SizedBox(
                            width: double.infinity,
                            height: 32,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF2563EB)),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.photo_library_outlined, size: 14, color: Color(0xFF2563EB)),
                              label: const Text(
                                'Change Photo',
                                style: TextStyle(color: Color(0xFF2563EB), fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                              onPressed: _showImageSourceDialog,
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Remove Photo Button
                          SizedBox(
                            width: double.infinity,
                            height: 32,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFFFCA5A5)),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded, size: 14, color: Color(0xFFEF4444)),
                              label: const Text(
                                'Remove Photo',
                                style: TextStyle(color: Color(0xFFEF4444), fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                              onPressed: _removePhoto,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Card 2: Banner Image (Fixed)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.image_outlined, color: Color(0xFF2563EB), size: 16),
                              const SizedBox(width: 4),
                              const Text(
                                'Banner Image',
                                style: TextStyle(
                                  color: Color(0xFF1E293B),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.lock, color: Color(0xFFEF4444), size: 10),
                                    SizedBox(width: 2),
                                    Text(
                                      'Fixed',
                                      style: TextStyle(
                                        color: Color(0xFFEF4444),
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/Banner(NTTF).png',
                              height: 84,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, _, __) => Container(
                                height: 84,
                                color: const Color(0xFFE2E8F0),
                                child: const Center(
                                  child: Icon(Icons.school, color: Color(0xFF94A3B8), size: 28),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Center(
                            child: Text(
                              'NTTF Campus Building',
                              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Field 1: Admin Name
              _buildFieldLabel(Icons.person, 'Admin Name'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                decoration: _buildInputDecoration('Enter Admin full name'),
                validator: (val) => val == null || val.trim().isEmpty ? 'Admin Name is required' : null,
              ),

              const SizedBox(height: 16),

              // Field 2: Admin Branch (Fixed)
              Row(
                children: [
                  const Icon(Icons.account_tree_outlined, color: Color(0xFF2563EB), size: 16),
                  const SizedBox(width: 6),
                  const Text(
                    'Admin Branch',
                    style: TextStyle(
                      color: Color(0xFF1E293B),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.lock, color: Color(0xFFEF4444), size: 12),
                  const SizedBox(width: 2),
                  const Text(
                    'Fixed',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _branchController,
                readOnly: true,
                decoration: _buildInputDecoration('BTC').copyWith(
                  fillColor: const Color(0xFFF1F5F9),
                  filled: true,
                ),
              ),

              const SizedBox(height: 16),

              // Field 3: Admin Phone
              _buildFieldLabel(Icons.phone, 'Admin Phone'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: _buildInputDecoration('+91 8088400510'),
              ),

              const SizedBox(height: 16),

              // Field 4: Admin Email (Readonly)
              _buildFieldLabel(Icons.email, 'Admin Email'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _emailController,
                readOnly: true,
                decoration: _buildInputDecoration('gurugokul227@gmail.com').copyWith(
                  fillColor: const Color(0xFFF1F5F9),
                  filled: true,
                ),
              ),

              const SizedBox(height: 28),

              // Bottom Save Changes Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: const Text(
                    'Save Changes',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _isSaving ? null : _saveChanges,
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF2563EB), size: 16),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  InputDecoration _buildInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.6),
      ),
    );
  }
}
