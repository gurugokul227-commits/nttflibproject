import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import '../services/pwa_service.dart';
import '../theme/app_theme.dart';

/// Displays Web PWA offline status and automatic update notifications cleanly
/// above/below screens without altering the Android APK widget tree.
class PwaStatusOverlay extends StatefulWidget {
  final Widget child;

  const PwaStatusOverlay({super.key, required this.child});

  @override
  State<PwaStatusOverlay> createState() => _PwaStatusOverlayState();
}

class _PwaStatusOverlayState extends State<PwaStatusOverlay> {
  final PwaService _pwa = PwaService.instance;
  bool _offlineDismissed = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _pwa.addListener(_onPwaChanged);
    }
  }

  @override
  void dispose() {
    if (kIsWeb) {
      _pwa.removeListener(_onPwaChanged);
    }
    super.dispose();
  }

  void _onPwaChanged() {
    if (!mounted) return;
    if (_pwa.isOnline && _offlineDismissed) {
      _offlineDismissed = false;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return widget.child;
    }

    final showOffline = !_pwa.isOnline && !_offlineDismissed;
    final showUpdate = _pwa.updateAvailable && !_pwa.updateDismissedThisSession;
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accentBlue(context);

    return Stack(
      children: [
        widget.child,
        if (showOffline)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(12),
                  color: isDark ? AppConstants.darkElevated : const Color(0xFF1E293B),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.cloud_off_rounded, color: AppConstants.accentOrange, size: 18),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Offline Mode • Cached shell loaded. Firebase sync resumes when online.',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 16),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          onPressed: () => setState(() => _offlineDismissed = true),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (showUpdate)
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Material(
                  elevation: isDark ? 2 : 10,
                  borderRadius: BorderRadius.circular(16),
                  color: isDark ? AppConstants.darkCard : Colors.white,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? AppConstants.darkBorder
                            : AppConstants.royalBlue.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.system_update_rounded, color: accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'New Update Available',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.headingText(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'A newer version of NTTF BookSphere is ready.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.secondaryText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: _pwa.isApplyingUpdate ? null : _pwa.dismissUpdateBannerForSession,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 34),
                          ),
                          child: Text(
                            'Later',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.secondaryText(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        ElevatedButton(
                          onPressed: _pwa.isApplyingUpdate ? null : _pwa.applyUpdate,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConstants.royalBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            minimumSize: const Size(0, 36),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: _pwa.isApplyingUpdate
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Update Now', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

