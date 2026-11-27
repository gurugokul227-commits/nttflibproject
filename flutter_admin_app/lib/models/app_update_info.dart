class AppUpdateInfo {
  final String latestVersion;
  final int latestVersionCode;
  final String apkUrl;
  final String sha256;
  final int minVersionCode;
  final bool isMandatory;
  final String releaseNotes;
  final bool enabled;
  final int fileSizeBytes;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestVersionCode,
    required this.apkUrl,
    this.sha256 = '',
    this.minVersionCode = 1,
    this.isMandatory = false,
    this.releaseNotes = '',
    this.enabled = true,
    this.fileSizeBytes = 0,
  });

  factory AppUpdateInfo.fromFirestore(Map<String, dynamic> data) {
    return AppUpdateInfo(
      latestVersion: (data['latestVersion'] ?? data['versionName'] ?? '1.0.0').toString(),
      latestVersionCode: (data['latestVersionCode'] ?? data['versionCode'] ?? 1) is int
          ? (data['latestVersionCode'] ?? data['versionCode'] ?? 1)
          : int.tryParse((data['latestVersionCode'] ?? data['versionCode'] ?? 1).toString()) ?? 1,
      apkUrl: (data['apkUrl'] ?? data['downloadUrl'] ?? '').toString().trim(),
      sha256: (data['sha256'] ?? data['checksum'] ?? '').toString().trim().toLowerCase(),
      minVersionCode: (data['minVersionCode'] ?? 1) is int
          ? (data['minVersionCode'] ?? 1)
          : int.tryParse((data['minVersionCode'] ?? 1).toString()) ?? 1,
      isMandatory: data['isMandatory'] == true || data['mandatory'] == true || data['forceUpdate'] == true,
      releaseNotes: (data['releaseNotes'] ?? data['notes'] ?? '').toString(),
      enabled: data['enabled'] != false,
      fileSizeBytes: (data['fileSizeBytes'] ?? 0) is int
          ? (data['fileSizeBytes'] ?? 0)
          : int.tryParse((data['fileSizeBytes'] ?? 0).toString()) ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latestVersion': latestVersion,
      'latestVersionCode': latestVersionCode,
      'apkUrl': apkUrl,
      'sha256': sha256,
      'minVersionCode': minVersionCode,
      'isMandatory': isMandatory,
      'releaseNotes': releaseNotes,
      'enabled': enabled,
      'fileSizeBytes': fileSizeBytes,
    };
  }

  bool isUpdateAvailable(int currentVersionCode) {
    return enabled && apkUrl.isNotEmpty && latestVersionCode > currentVersionCode;
  }

  bool isForceUpdate(int currentVersionCode) {
    return isMandatory || currentVersionCode < minVersionCode;
  }
}

