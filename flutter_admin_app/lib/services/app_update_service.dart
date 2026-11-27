import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/app_update_info.dart';
import 'apk_updater_platform.dart';

export 'apk_updater_platform.dart' show ApkDownloadResult, apkFileExists;

class AppUpdateService {
  static const MethodChannel _channel = MethodChannel('com.nttf.booksphere.admin/apk_installer');
  static final AppUpdateService instance = AppUpdateService._internal();

  AppUpdateService._internal();

  factory AppUpdateService() => instance;

  /// Retrieves the installed package information from native Android
  Future<Map<String, dynamic>> getInstalledAppInfo() async {
    if (kIsWeb) {
      return {
        'packageName': 'com.nttf.booksphere.admin.web',
        'versionName': '1.0.1',
        'versionCode': 2,
      };
    }
    try {
      final info = await _channel.invokeMethod<Map>('getAppInfo');
      if (info != null) {
        return {
          'packageName': info['packageName']?.toString() ?? 'com.nttf.booksphere.admin',
          'versionName': info['versionName']?.toString() ?? '1.0.0',
          'versionCode': (info['versionCode'] is num) ? (info['versionCode'] as num).toInt() : 1,
        };
      }
    } catch (e) {
      debugPrint('[AppUpdateService] getAppInfo native error: $e');
    }
    return {
      'packageName': 'com.nttf.booksphere.admin',
      'versionName': '1.0.0',
      'versionCode': 1,
    };
  }

  /// Checks whether Android has granted permission to install unknown apps (Android 8.0+)
  Future<bool> canRequestPackageInstalls() async {
    if (kIsWeb) return false;
    try {
      final canInstall = await _channel.invokeMethod<bool>('canRequestPackageInstalls');
      return canInstall ?? true;
    } catch (e) {
      debugPrint('[AppUpdateService] canRequestPackageInstalls error: $e');
      return true;
    }
  }

  /// Opens the Android system settings page for "Install unknown apps" for this app
  Future<void> openInstallPermissionSettings() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('openInstallPermissionSettings');
    } catch (e) {
      debugPrint('[AppUpdateService] openInstallPermissionSettings error: $e');
    }
  }

  /// Requests native Android Package Installer to install the downloaded APK
  Future<bool> installApk(String filePath) async {
    if (kIsWeb) return false;
    try {
      final success = await _channel.invokeMethod<bool>('installApk', {'filePath': filePath});
      return success ?? false;
    } catch (e) {
      debugPrint('[AppUpdateService] installApk native error: $e');
      rethrow;
    }
  }

  /// Fetches the latest remote update configuration from Firestore
  Future<AppUpdateInfo?> checkRemoteUpdate() async {
    if (kIsWeb) return null;
    try {
      final docSnap = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('admin_apk')
          .get();

      if (docSnap.exists && docSnap.data() != null) {
        return AppUpdateInfo.fromFirestore(docSnap.data()!);
      }

      // Check secondary location: 'app_updates/admin_apk'
      final altSnap = await FirebaseFirestore.instance
          .collection('app_updates')
          .doc('admin_apk')
          .get();

      if (altSnap.exists && altSnap.data() != null) {
        return AppUpdateInfo.fromFirestore(altSnap.data()!);
      }
    } catch (e) {
      debugPrint('[AppUpdateService] checkRemoteUpdate error: $e');
    }
    return null;
  }

  /// Saves or updates the remote update configuration in Firestore
  Future<void> saveRemoteUpdate(AppUpdateInfo info) async {
    try {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('admin_apk')
          .set(info.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('[AppUpdateService] saveRemoteUpdate error: $e');
      rethrow;
    }
  }

  /// Normalizes and transforms popular file hosting links to direct binary downloads
  static String normalizeDownloadUrl(String url) {
    final trimmed = url.trim();
    final driveMatch = RegExp(r'drive\.google\.com\/(?:file\/d\/|uc\?.*id=)([a-zA-Z0-9_-]+)').firstMatch(trimmed);
    if (driveMatch != null) {
      final fileId = driveMatch.group(1);
      return 'https://drive.usercontent.google.com/download?id=$fileId&export=download&confirm=t';
    }
    if (trimmed.contains('dropbox.com') && trimmed.contains('dl=0')) {
      return trimmed.replaceAll('dl=0', 'dl=1');
    }
    return trimmed;
  }

  /// Downloads the APK file from secure HTTPS URL with real byte progress reporting
  Future<ApkDownloadResult> downloadApk({
    required String downloadUrl,
    required void Function(double progress, int receivedBytes, int totalBytes) onProgress,
    String? expectedSha256,
  }) async {
    return downloadApkNative(
      downloadUrl: downloadUrl,
      onProgress: onProgress,
      expectedSha256: expectedSha256,
    );
  }
}
