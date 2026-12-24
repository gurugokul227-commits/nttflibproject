import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import '../config/app_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/app_lock_controller.dart';
import '../services/app_update_service.dart';
import '../widgets/app_update_dialog.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _hasNavigated = false;
  Timer? _fallbackTimer;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _animController.forward();
    Future.microtask(() {
      if (mounted) context.read<AuthProvider>().checkAutoLogin();
    });
    _initializeVideoPlayer();
  }

  Future<void> _initializeVideoPlayer() async {
    try {
      final controller = VideoPlayerController.asset('assets/videos/LoginEffect.mp4');
      _videoController = controller;

      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _isVideoInitialized = true;
      });

      controller.addListener(_videoListener);
      await controller.setLooping(false);
      await controller.setVolume(0.0); // Muted - remove startup sound completely
      await controller.play();

      final duration = controller.value.duration;
      final playTime = duration > Duration.zero ? duration + const Duration(milliseconds: 300) : const Duration(seconds: 3);

      _fallbackTimer = Timer(playTime, () {
        if (!_hasNavigated) {
          _navigateToNext();
        }
      });
    } catch (e) {
      debugPrint('[Splash] Video playback fallback: $e');
      _fallbackTimer = Timer(const Duration(milliseconds: 2400), () {
        if (!_hasNavigated) {
          _navigateToNext();
        }
      });
    }
  }

  void _videoListener() {
    final controller = _videoController;
    if (controller == null || _hasNavigated) return;

    if (controller.value.isInitialized) {
      final position = controller.value.position;
      final duration = controller.value.duration;

      if (duration > Duration.zero && position >= duration) {
        _navigateToNext();
      }
    }
  }

  Future<void> _navigateToNext() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _fallbackTimer?.cancel();

    try {
      _videoController?.removeListener(_videoListener);
      _videoController?.pause();
    } catch (_) {}

    // Check for Remote Android APK Updates (Web uses PWA Service Worker updates instead)
    if (!kIsWeb) {
      try {
        final updateService = AppUpdateService.instance;
        final updateInfo = await updateService.checkRemoteUpdate();
        if (updateInfo != null) {
          final installed = await updateService.getInstalledAppInfo();
          final installedCode = installed['versionCode'] as int? ?? 1;

          if (updateInfo.isUpdateAvailable(installedCode)) {
            if (!mounted) return;
            final isMandatory = updateInfo.isForceUpdate(installedCode);
            await AppUpdateDialog.show(
              context,
              updateInfo: updateInfo,
              isMandatory: isMandatory,
            );
            if (!mounted) return;
            if (isMandatory) return; // Block further flow until app is updated
          }
        }
      } catch (e) {
        debugPrint('[Splash] Update check error: $e');
      }
    }

    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final isLoggedIn = await auth.checkAutoLogin();
    if (!mounted) return;

    if (isLoggedIn && auth.isAuthenticated) {
      AppLockController.instance.setUserSessionActive(true);
      final themeProv = context.read<ThemeProvider>();
      if (auth.currentAdmin != null) {
        themeProv.setAdminUid(auth.currentAdmin!.uid);
        context.read<LanguageProvider>().setAdminUid(auth.currentAdmin!.uid);
      }

      final prefs = await SharedPreferences.getInstance();
      final pin = prefs.getString('admin_pin_code') ?? '';
      final biometrics = prefs.getBool('admin_biometrics_enabled') ?? false;

      if (!mounted) return;
      if (pin.isNotEmpty || (!kIsWeb && biometrics)) {
        AppLockController.instance.markLockScreenShown();
        Navigator.pushReplacementNamed(context, '/lock');
      } else {
        AppLockController.instance.markUnlocked();
        Navigator.pushReplacementNamed(context, '/dashboard');
      }
    } else {
      AppLockController.instance.setUserSessionActive(false);
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    if (_videoController != null) {
      _videoController!.removeListener(_videoListener);
      _videoController!.dispose();
    }
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? AppConstants.darkBgMain : Colors.white;
    final surfaceBg = isDark ? AppConstants.darkCard : Colors.white;
    final titleColor = isDark ? AppConstants.darkTextPrimary : const Color(0xFF1E293B);
    final subColor = isDark ? AppConstants.darkTextSecondary : const Color(0xFF64748B);
    final mottoColor = isDark ? AppConstants.darkTextSecondary : const Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Top padding
              const SizedBox(height: 20),

              // Center: Animation / Logo & Clean App Loading
              Expanded(
                child: Center(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Video or Logo
                          if (_isVideoInitialized && _videoController != null)
                            Container(
                              constraints: const BoxConstraints(maxWidth: 320, maxHeight: 240),
                              decoration: BoxDecoration(
                                color: surfaceBg,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AspectRatio(
                                aspectRatio: _videoController!.value.aspectRatio,
                                child: VideoPlayer(_videoController!),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: surfaceBg,
                                borderRadius: BorderRadius.circular(24),
                                border: isDark
                                    ? Border.all(color: AppConstants.darkBorder)
                                    : null,
                                boxShadow: isDark
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: AppConstants.royalBlue.withValues(alpha: 0.12),
                                          blurRadius: 24,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                              ),
                              child: Image.asset(
                                'assets/images/LOGO.png',
                                width: 120,
                                height: 120,
                                fit: BoxFit.contain,
                              ),
                            ),

                          const SizedBox(height: 28),

                          // App Title
                          Text(
                            'NTTF BookSphere',
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'ADMIN APPLICATION',
                            style: TextStyle(
                              color: AppConstants.accentOrange,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.2,
                            ),
                          ),

                          const SizedBox(height: 36),

                          // Clean modern circular progress
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isDark ? AppConstants.darkAccentBlue : AppConstants.royalBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Loading library services...',
                            style: TextStyle(
                              color: subColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom Motto
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/images/LOGO.png',
                      height: 22,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Securing your future with your own hands',
                      style: TextStyle(
                        color: mottoColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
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
}
