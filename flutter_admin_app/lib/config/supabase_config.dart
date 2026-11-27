import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://kdwmcukzouharobopfrn.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_lMe1WJqfrWDP1faTAnkTEA_jRytZRY2';
  static const String bucketName = 'course-materials';

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      if (kDebugMode) {
        print('[Supabase] ✅ Connected to Supabase Storage: $supabaseUrl');
      }
    } catch (e) {
      if (kDebugMode) {
        print('[Supabase] Initialization error: $e');
      }
    }
  }
}
