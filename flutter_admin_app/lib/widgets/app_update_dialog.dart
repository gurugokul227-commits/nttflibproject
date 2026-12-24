import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import '../models/app_update_info.dart';
import '../services/app_update_service.dart';
import '../theme/app_theme.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo? updateInfo;
  final bool isMandatory;

  const AppUpdateDialog({
    super.key,
    this.updateInfo,
    this.isMandatory = false,
  });

  /// Static helper to display the centered update dialog
  static Future<bool?> show(
    BuildContext context, {
    AppUpdateInfo? updateInfo,
    bool isMandatory = false,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: !isMandatory,
      builder: (ctx) => AppUpdateDialog(
        updateInfo: updateInfo,
        isMandatory: isMandatory,
      ),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> with WidgetsBindingObserver {
  final AppUpdateService _updateService = AppUpdateService.instance;

  bool _isDownloading = false;
  double _progress = 0.0;
  String? _statusText;
  String? _errorMessage;
  ApkDownloadResult? _downloadedFile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkIfUpdatedOnResume();
      _checkPermissionOnResume();
    }
  }

  /// When returning from Android Package Installer, check if new version is installed
  Future<void> _checkIfUpdatedOnResume() async {
    final installed = await _updateService.getInstalledAppInfo();
    final installedCode = installed['versionCode'] as int? ?? 1;

    final targetCode = widget.updateInfo?.latestVersionCode ?? 0;
    if (targetCode > 0 && installedCode >= targetCode) {
      if (mounted) {
        Navigator.pop(context, true);
        Navigator.pushReplacementNamed(context, '/splash');
      }
    }
  }

  /// When returning from Android settings ("Install unknown apps"), resume installer if granted
  Future<void> _checkPermissionOnResume() async {
    final canInstall = await _updateService.canRequestPackageInstalls();
    if (canInstall && _downloadedFile != null && await apkFileExists(_downloadedFile!.path)) {
      if (mounted) {
        setState(() {
          _errorMessage = null;
          _statusText = 'Opening package installer...';
          _isDownloading = true;
        });
      }
      try {
        await _updateService.installApk(_downloadedFile!.path);
      } catch (e) {
        if (mounted) {
          setState(() {
            _isDownloading = false;
            _errorMessage = 'Installation launch error: $e';
          });
        }
      }
    }
  }

  Future<void> _startUpdate() async {
    setState(() {
      _isDownloading = true;
      _progress = 0.02;
      _statusText = 'Starting download...';
      _errorMessage = null;
    });

    try {
      AppUpdateInfo? info = widget.updateInfo;
      info ??= await _updateService.checkRemoteUpdate();

      if (info == null || info.apkUrl.trim().isEmpty) {
        throw Exception('No valid update URL found in remote configuration. Please configure the APK download link in Firebase (app_config/admin_apk).');
      }

      // If already downloaded and valid, attempt install directly
      if (_downloadedFile != null && await apkFileExists(_downloadedFile!.path)) {
        final canInstall = await _updateService.canRequestPackageInstalls();
        if (!canInstall) {
          setState(() {
            _isDownloading = false;
            _errorMessage = 'Permission required: Android requires "Install unknown apps" permission to update. Tap below to enable it.';
          });
          await _updateService.openInstallPermissionSettings();
          return;
        }

        setState(() {
          _progress = 1.0;
          _statusText = 'Opening package installer...';
        });
        await _updateService.installApk(_downloadedFile!.path);
        return;
      }

      // Download APK with progress
      final downloaded = await _updateService.downloadApk(
        downloadUrl: info.apkUrl,
        expectedSha256: info.sha256,
        onProgress: (ratio, received, total) {
          if (mounted) {
            setState(() {
              _progress = ratio;
              final percent = (ratio * 100).toInt();
              if (total > 0) {
                final receivedMb = (received / (1024 * 1024)).toStringAsFixed(1);
                final totalMb = (total / (1024 * 1024)).toStringAsFixed(1);
                _statusText = 'Downloading... $percent% ($receivedMb MB / $totalMb MB)';
              } else {
                _statusText = 'Downloading... $percent%';
              }
            });
          }
        },
      );

      _downloadedFile = downloaded;

      // Verification state
      setState(() {
        _progress = 1.0;
        _statusText = 'Verifying package integrity...';
      });

      await Future.delayed(const Duration(milliseconds: 300));

      // Check Android 8+ install permission before launching installer
      final canInstall = await _updateService.canRequestPackageInstalls();
      if (!canInstall) {
        setState(() {
          _isDownloading = false;
          _errorMessage = 'Permission required: Android requires "Install unknown apps" permission to update. Tap below to enable it.';
        });
        await _updateService.openInstallPermissionSettings();
        return;
      }

      // Launch native Android Package Installer
      setState(() {
        _statusText = 'Opening package installer...';
      });

      await _updateService.installApk(downloaded.path);
    } catch (e) {
      debugPrint('[AppUpdateDialog] Error: $e');
      if (mounted) {
        String msg = e.toString().replaceFirst('Exception: ', '');
        if (msg.contains('404')) {
          msg = 'The update APK could not be found at the configured URL (HTTP 404). Please verify that the APK download link in Firebase is valid and publicly accessible.';
        }
        setState(() {
          _isDownloading = false;
          _errorMessage = msg;
          _statusText = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    final boxBg = isDark ? AppConstants.darkCard : Colors.white;
    final titleColor = AppTheme.headingText(context);
    final headerColor = AppTheme.secondaryText(context);
    final notesColor = isDark ? AppConstants.darkTextPrimary : const Color(0xFF1E293B);

    final buttonBg = isDark ? AppConstants.royalBlue : const Color(0xFF2563EB);
    const buttonTextColor = Colors.white;
    final buttonBorder = isDark
        ? const BorderSide(color: AppConstants.darkBorder, width: 1.0)
        : BorderSide.none;

    final progressTrackColor = isDark ? AppConstants.darkElevated : const Color(0xFFE2E8F0);
    final progressIndicatorColor = isDark ? AppConstants.darkAccentBlue : const Color(0xFF2563EB);

    final rawNotes = widget.updateInfo?.releaseNotes.trim() ?? '';
    final notesText = rawNotes.isNotEmpty ? rawNotes : 'Fix known issues';

    return PopScope(
      canPop: !widget.isMandatory && !_isDownloading,
      child: Center(
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          elevation: 0,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 380),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: boxBg,
              borderRadius: BorderRadius.circular(20),
              border: isDark ? Border.all(color: AppConstants.darkBorder) : null,
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Title + optional Close button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Discover a new version',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (!widget.isMandatory && !_isDownloading)
                      GestureDetector(
                        onTap: () => Navigator.pop(context, false),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark ? AppConstants.darkElevated : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: headerColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Subtitle: Update Instructions:
                Text(
                  'Update Instructions:',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: headerColor,
                  ),
                ),
                const SizedBox(height: 8),

                // Instructions body text: Fix known issues (or release notes)
                Text(
                  notesText,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: notesColor,
                  ),
                ),
                const SizedBox(height: 24),

                // Downloading progress or action button
                if (_isDownloading) ...[
                  // Animated Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _progress.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: progressTrackColor,
                      valueColor: AlwaysStoppedAnimation<Color>(progressIndicatorColor),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _statusText ?? 'Processing update...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: headerColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${(_progress * 100).toInt()}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                ] else if (_errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.errorBg(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.errorText(context).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.errorText(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _startUpdate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonBg,
                        foregroundColor: buttonTextColor,
                        side: buttonBorder,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _downloadedFile != null ? 'Open Package Installer' : 'Retry Update',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ] else ...[
                  // Update Now Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _startUpdate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonBg,
                        foregroundColor: buttonTextColor,
                        side: buttonBorder,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Update Now',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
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
