import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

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

String _normalizeDownloadUrl(String url) {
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

Future<String> _computeSha256(File file) async {
  final stream = file.openRead();
  final digest = await sha256.bind(stream).first;
  return digest.toString().toLowerCase();
}

Future<bool> apkFileExists(String path) async {
  if (path.isEmpty) return false;
  return File(path).exists();
}

Future<ApkDownloadResult> downloadApkNative({
  required String downloadUrl,
  required void Function(double progress, int receivedBytes, int totalBytes) onProgress,
  String? expectedSha256,
}) async {
  String finalUrl = _normalizeDownloadUrl(downloadUrl);

  if (!finalUrl.toLowerCase().startsWith('https://')) {
    throw Exception('Insecure download URL: APK downloads must use HTTPS.');
  }

  final client = http.Client();
  IOSink? fileSink;

  try {
    http.StreamedResponse? response;
    int redirectCount = 0;
    String? cookies;

    while (redirectCount < 8) {
      final request = http.Request('GET', Uri.parse(finalUrl));
      request.headers['User-Agent'] = 'Mozilla/5.0 (Linux; Android) NTTF-BookSphere-Updater';
      if (cookies != null) {
        request.headers['Cookie'] = cookies;
      }
      request.followRedirects = true;
      request.maxRedirects = 8;

      final res = await client.send(request);

      if (res.headers.containsKey('set-cookie')) {
        cookies = res.headers['set-cookie'];
      }

      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.containsKey('location')) {
        final loc = res.headers['location']!;
        finalUrl = Uri.parse(finalUrl).resolve(loc).toString();
        redirectCount++;
        continue;
      }

      response = res;
      break;
    }

    if (response == null || response.statusCode < 200 || response.statusCode >= 300) {
      final code = response?.statusCode ?? 500;
      throw HttpException('Server responded with HTTP $code. Please verify that the APK download link is public and valid.');
    }

    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.contains('text/html')) {
      final htmlBody = await response.stream.bytesToString();

      final confirmHrefMatch = RegExp(r'href="([^"]*confirm=[^"]*)"').firstMatch(htmlBody);
      final formActionMatch = RegExp(r'action="([^"]+)"').firstMatch(htmlBody);
      final tokenMatch = RegExp(r'confirm=([a-zA-Z0-9_-]+)').firstMatch(htmlBody);

      String? followUrl;
      if (confirmHrefMatch != null) {
        final rawHref = confirmHrefMatch.group(1)!;
        followUrl = rawHref.startsWith('http') ? rawHref : Uri.parse(finalUrl).resolve(rawHref).toString();
      } else if (formActionMatch != null) {
        final action = formActionMatch.group(1)!;
        final token = tokenMatch?.group(1) ?? 't';
        final driveId = RegExp(r'[?&]id=([a-zA-Z0-9_-]+)').firstMatch(finalUrl)?.group(1) ?? '';
        followUrl = '$action?id=$driveId&export=download&confirm=$token';
      }

      if (followUrl != null) {
        final confirmReq = http.Request('GET', Uri.parse(followUrl));
        confirmReq.headers['User-Agent'] = 'Mozilla/5.0 (Linux; Android) NTTF-BookSphere-Updater';
        if (cookies != null) {
          confirmReq.headers['Cookie'] = cookies;
        }
        confirmReq.followRedirects = true;
        response = await client.send(confirmReq);

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw HttpException('Google Drive returned HTTP ${response.statusCode} on confirmation.');
        }
      } else {
        throw Exception(
          'Google Drive returned a web page instead of the APK. '
          'Please verify that the file sharing permissions in Google Drive are set to "Anyone with the link".',
        );
      }
    }

    final contentLength = response.contentLength ?? 0;

    Directory? targetDir;
    try {
      final extDirs = await getExternalCacheDirectories();
      if (extDirs != null && extDirs.isNotEmpty) {
        targetDir = extDirs.first;
      }
    } catch (_) {}
    targetDir ??= await getTemporaryDirectory();

    final targetFile = File('${targetDir.path}/nttf_booksphere_update.apk');

    if (await targetFile.exists()) {
      try {
        await targetFile.delete();
      } catch (_) {}
    }

    fileSink = targetFile.openWrite();
    int received = 0;

    await for (final chunk in response.stream) {
      fileSink.add(chunk);
      received += chunk.length;

      final double progressRatio = contentLength > 0
          ? (received / contentLength).clamp(0.0, 1.0)
          : 0.5;

      onProgress(progressRatio, received, contentLength);
    }

    await fileSink.flush();
    await fileSink.close();
    fileSink = null;

    final length = await targetFile.length();
    if (length == 0) {
      throw Exception('Downloaded APK is empty (0 bytes).');
    }

    if (contentLength > 0 && length < contentLength) {
      throw Exception('Download was interrupted: received $length of $contentLength bytes.');
    }

    final raf = await targetFile.open();
    final header = await raf.read(2);
    await raf.close();
    if (header.length >= 2 && (header[0] != 0x50 || header[1] != 0x4B)) {
      try {
        await targetFile.delete();
      } catch (_) {}
      throw Exception(
        'Downloaded file is not a valid APK package (received web page instead of APK binary). '
        'Please ensure the Google Drive file permissions are set to "Anyone with the link".',
      );
    }

    final calculatedSha = await _computeSha256(targetFile);
    if (expectedSha256 != null && expectedSha256.trim().isNotEmpty) {
      final cleanExpected = expectedSha256.trim().toLowerCase();
      if (calculatedSha != cleanExpected) {
        try {
          await targetFile.delete();
        } catch (_) {}
        throw Exception(
          'SHA-256 Verification Failed!\nExpected: $cleanExpected\nCalculated: $calculatedSha',
        );
      }
    }

    return ApkDownloadResult(
      path: targetFile.path,
      sizeBytes: length,
      sha256: calculatedSha,
    );
  } finally {
    if (fileSink != null) {
      try {
        await fileSink.close();
      } catch (_) {}
    }
    client.close();
  }
}

