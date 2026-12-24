import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../config/app_constants.dart';
import '../models/admin_user.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/theme_provider.dart';
import '../services/app_lock_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/user_avatar.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> with TickerProviderStateMixin {
  // Pulsing glow aura controller
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Staggered entrance animation controller
  late AnimationController _entranceController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  // Rotating Video Player for LOGIN_PAGE.mp4
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _videoLoadFailed = false;

  bool _isSigningIn = false;

  @override
  void initState() {
    super.initState();

    // 1. Pulsing Glow Aura (ripples outward behind the emblem)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeOutQuad,
    );

    // 2. Entrance Animation (graceful fade and scale on launch)
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _entranceController.forward();

    // 4. Initialize muted looping LOGIN_PAGE.mp4 video
    _initVideoPlayer();

    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final err = context.read<AuthProvider>().errorMessage;
        if (err != null && err.isNotEmpty) {
          _showWebAuthError(err);
        }
      });
    }
  }

  Future<void> _initVideoPlayer() async {
    try {
      final controller = VideoPlayerController.asset('assets/videos/LOGIN_PAGE.mp4');
      _videoController = controller;

      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0.0); // Completely muted - remove sound
      await controller.play();

      if (mounted) {
        setState(() {
          _isVideoInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('[AdminLogin] Error initializing LOGIN_PAGE.mp4: $e');
      if (mounted) {
        setState(() {
          _videoLoadFailed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _entranceController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _showWebAuthError(String rawError) {
    final displayMsg = rawError.contains('unauthorized-domain')
        ? 'Domain not authorized in Firebase Console (Authentication → Settings → Authorized domains).'
        : rawError.replaceFirst('Authentication error: ', '');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(displayMsg),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleGoogleSignIn({String? preferredEmail}) async {
    if (_isSigningIn) return;
    setState(() => _isSigningIn = true);

    final auth = context.read<AuthProvider>();

    try {
      final success = await auth.signInWithGoogle(preferredEmail: preferredEmail);
      if (!mounted) return;

      if (success) {
        AppLockController.instance.setUserSessionActive(true);
        AppLockController.instance.markUnlocked();
        if (auth.currentAdmin != null) {
          context.read<ThemeProvider>().setAdminUid(auth.currentAdmin!.uid);
          context.read<LanguageProvider>().setAdminUid(auth.currentAdmin!.uid);
        }
        Navigator.pushReplacementNamed(context, '/dashboard');
      } else if (auth.errorMessage != null) {
        if (kIsWeb) {
          _showWebAuthError(auth.errorMessage!);
        } else {
          _showAccountSelectorSheet();
        }
      }
    } catch (e) {
      if (mounted) {
        if (kIsWeb) {
          _showWebAuthError('Sign-in failed: $e');
        } else {
          _showAccountSelectorSheet();
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  void _showAccountSelectorSheet() async {
    final auth = context.read<AuthProvider>();
    final admins = await auth.getAvailableAdmins();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = AppTheme.isDark(ctx);
        final sheetBg = isDark ? AppConstants.darkCard : Colors.white;
        final headingColor = AppTheme.headingText(ctx);
        final subColor = AppTheme.secondaryText(ctx);
        final accent = AppTheme.accentBlue(ctx);
        final borderColor = AppTheme.borderSubtle(ctx);

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: isDark ? Border(top: BorderSide(color: borderColor)) : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark ? accent.withValues(alpha: 0.14) : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.account_circle_rounded, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choose Administrator Account',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: headingColor),
                      ),
                      Text(
                        'Select your verified Google Admin profile',
                        style: TextStyle(fontSize: 12, color: subColor),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 12),
              if (admins.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('Connecting to verified admin records...', style: TextStyle(color: subColor)),
                  ),
                )
              else
                ...admins.map((adm) => _buildAdminAccountTile(ctx, adm)),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminAccountTile(BuildContext sheetContext, AdminUser admin) {
    final isDark = AppTheme.isDark(sheetContext);
    final tileBg = isDark ? AppConstants.darkElevated : const Color(0xFFF8FAFC);
    final borderColor = AppTheme.borderSubtle(sheetContext);
    final headingColor = AppTheme.headingText(sheetContext);
    final subColor = AppTheme.secondaryText(sheetContext);
    final accent = AppTheme.accentBlue(sheetContext);

    return InkWell(
      onTap: () {
        Navigator.pop(sheetContext);
        _handleGoogleSignIn(preferredEmail: admin.email);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tileBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            UserAvatar(
              displayName: admin.displayName,
              photoUrl: admin.photoURL,
              radius: 20,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    admin.displayName,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: headingColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    admin.email,
                    style: TextStyle(fontSize: 12, color: subColor),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? accent.withValues(alpha: 0.14) : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                admin.role,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final backgroundColor = isDark ? AppConstants.darkBgMain : const Color(0xFFFFFDF5);
    final titleColor = isDark ? AppConstants.darkTextPrimary : const Color(0xFF1E293B);
    final subColor = isDark ? AppConstants.darkTextSecondary : const Color(0xFF475569);
    final badgeAccent = isDark ? AppConstants.darkAccentBlue : const Color(0xFF0284C7);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Top Spacer
                  const SizedBox(height: 24),

                  // Center Stage: Animated Rotating Emblem + Typography + Centered Google Button
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // 1. ANIMATED ROTATING VIDEO EMBLEM (LOGIN_PAGE.mp4)
                            _buildAnimatedEmblem(),

                            const SizedBox(height: 32),

                            // 2. UNIVERSITY TITLE & SUBTITLE
                            Text(
                              'Nettur Technical Training Foundation',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                                letterSpacing: 0.3,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppConstants.darkCard
                                    : badgeAccent.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isDark
                                      ? AppConstants.darkBorder
                                      : badgeAccent.withValues(alpha: 0.18),
                                ),
                              ),
                              child: Text(
                                'BookSphere • Admin Portal',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: badgeAccent,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),

                            const SizedBox(height: 48),

                            // 3. CENTERED "CONTINUE WITH GOOGLE" BUTTON
                            _buildCenteredGoogleLoginButton(),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom Stage: "Powered By NTTF" Footer
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE86024),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Powered By NTTF',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: subColor,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: badgeAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Centerpiece Animated Rotating Video Emblem (LOGIN_PAGE.mp4)
  /// Fixed outer container dimensions prevent any shaking or vertical jitter of surrounding content
  Widget _buildAnimatedEmblem() {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accentBlue(context);

    return SizedBox(
      width: 250,
      height: 250,
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Outer Expanding Glow Ring (confined inside fixed 250x250 bounding box)
              Container(
                width: 204 + (_pulseAnimation.value * 32),
                height: 204 + (_pulseAnimation.value * 32),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(
                    alpha: (1.0 - _pulseAnimation.value) * (isDark ? 0.08 : 0.12),
                  ),
                ),
              ),

              if (!isDark)
                // Soft Aura Glow behind the circular emblem in light mode
                Container(
                  width: 204,
                  height: 204,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE86024).withValues(alpha: 0.18),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                      BoxShadow(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.20),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),

              // Enlarged Rotating 3D Emblem from LOGIN_PAGE.mp4 inside seamless circular frame (200x200)
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? AppConstants.darkCard : const Color(0xFFFAF8F2),
                  border: Border.all(
                    color: isDark
                        ? AppConstants.darkBorder
                        : const Color(0xFF0284C7).withValues(alpha: 0.28),
                    width: isDark ? 2.0 : 3.0,
                  ),
                ),
                child: ClipOval(
                  child: _isVideoInitialized && _videoController != null
                      ? SizedBox(
                          width: 200,
                          height: 200,
                          child: FittedBox(
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: _videoController!.value.size.width,
                              height: _videoController!.value.size.height,
                              child: VideoPlayer(_videoController!),
                            ),
                          ),
                        )
                      : _videoLoadFailed
                          ? Image.asset(
                              'assets/images/AppLogo.png',
                              width: 200,
                              height: 200,
                              fit: BoxFit.cover,
                            )
                          : const Center(
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Color(0xFF0284C7),
                                ),
                              ),
                            ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Centered, Attractive Google Login Button
  Widget _buildCenteredGoogleLoginButton() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 340),
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSigningIn ? null : () => _handleGoogleSignIn(),
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.white.withValues(alpha: 0.2),
          highlightColor: Colors.white.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isSigningIn) ...[
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Connecting to Google...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ] else ...[
                  // White circular container with Google 'G'
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(6),
                    child: Image.network(
                      'https://www.vectorlogo.zone/logos/google/google-icon.svg',
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.g_mobiledata_rounded,
                        color: Color(0xFF0284C7),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Continue with Google',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
