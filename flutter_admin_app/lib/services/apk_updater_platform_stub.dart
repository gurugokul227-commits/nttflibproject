class ApkDownloadResult {
  final String path;
  final int sizeBytes;
  final String sha256;

  const ApkDownloadResult({
    required this.path,
    required this.sizeBytes,
    required this.sha256,
  });
}

Future<ApkDownloadResult> downloadApkNative({
  required String downloadUrl,
  required void Function(double progress, int receivedBytes, int totalBytes) onProgress,
  String? expectedSha256,
}) {
  throw UnsupportedError('APK download is only supported on Android devices.');
}

Future<bool> apkFileExists(String path) async => false;

