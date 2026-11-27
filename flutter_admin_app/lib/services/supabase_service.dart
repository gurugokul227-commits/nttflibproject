import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  final SupabaseClient _client = SupabaseConfig.client;
  static const String _bucket = SupabaseConfig.bucketName;

  /// Upload file bytes to Supabase Storage
  Future<String?> uploadFileBytes({
    required String storagePath,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    try {
      await _client.storage.from(_bucket).uploadBinary(
        storagePath,
        bytes,
        fileOptions: FileOptions(
          contentType: mimeType,
          upsert: true,
        ),
      );

      final String publicUrl = _client.storage.from(_bucket).getPublicUrl(storagePath);
      if (kDebugMode) {
        print('[Supabase] ✅ Uploaded successfully to $storagePath -> $publicUrl');
      }
      return publicUrl;
    } catch (e) {
      if (kDebugMode) {
        print('[Supabase] Upload error: $e');
      }
      rethrow;
    }
  }

  /// Remove file from Supabase Storage
  Future<void> deleteFile(String storagePath) async {
    try {
      if (storagePath.isEmpty) return;
      await _client.storage.from(_bucket).remove([storagePath]);
      if (kDebugMode) {
        print('[Supabase] 🗑️ Deleted file from storage: $storagePath');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Supabase] Delete error for $storagePath: $e');
      }
    }
  }

  /// Get public URL for a given storage path
  String getPublicUrl(String storagePath) {
    return _client.storage.from(_bucket).getPublicUrl(storagePath);
  }
}
