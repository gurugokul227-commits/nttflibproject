import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_constants.dart';

class AiAssistantService {
  static const String _prefKeyServerUrl = 'ai_server_url';

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKeyServerUrl) ?? AppConstants.defaultAiServerUrl;
  }

  Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyServerUrl, url.trim().replaceAll(RegExp(r'/+$'), ''));
  }

  /// Sends a chat message to the Python Flask backend (/api/chat)
  Future<String> sendMessage(String message, {String language = 'en'}) async {
    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl/api/chat');

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': message,
              'language': language,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['reply'] ?? 'No response received from assistant.';
      } else {
        return 'Server returned status code: ${response.statusCode}';
      }
    } on TimeoutException {
      return '⚠️ Request timed out. Please check if the Python AI server is running at $baseUrl';
    } catch (e) {
      if (kDebugMode) {
        print('[AiAssistantService] Connection error: $e');
      }
      return '⚠️ Unable to connect to Library AI Assistant server at $baseUrl.\n'
          'Please ensure START_ADMIN_PORTAL.bat or Admin(AI).py is running.';
    }
  }

  /// Checks server health status (/api/status)
  Future<bool> checkServerOnline() async {
    try {
      final baseUrl = await getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/status');
      final response = await http.get(uri).timeout(const Duration(seconds: 4));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Resets chat conversation (/api/reset)
  Future<bool> resetConversation() async {
    try {
      final baseUrl = await getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/reset');
      final response = await http.post(uri).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
