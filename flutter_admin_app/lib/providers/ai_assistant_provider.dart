import 'package:flutter/material.dart';
import '../services/ai_assistant_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class AiAssistantProvider extends ChangeNotifier {
  final AiAssistantService _aiService = AiAssistantService();

  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _isOnline = false;
  String _language = 'en'; // 'en', 'kn', 'hi'
  String _serverUrl = '';

  List<ChatMessage> get messages => _messages;
  bool get isTyping => _isTyping;
  bool get isOnline => _isOnline;
  String get language => _language;
  String get currentLanguage => _language;
  String get serverUrl => _serverUrl;

  AiAssistantProvider() {
    _initProvider();
  }

  Future<void> _initProvider() async {
    _serverUrl = await _aiService.getBaseUrl();
    await checkStatus();
    _addInitialGreeting();
  }

  void _addInitialGreeting() {
    if (_messages.isNotEmpty) return;
    String greeting;
    if (_language == 'kn') {
      greeting = 'ನಮಸ್ಕಾರ! ನಾನು NTTF ಲೈಬ್ರರಿ AI ಸಹಾಯಕ. ನಾನು ನಿಮಗೆ ಹೇಗೆ ಸಹಾಯ ಮಾಡಲಿ?';
    } else if (_language == 'hi') {
      greeting = 'नमस्ते! मैं NTTF लाइब्रेरी AI सहायक हूँ। आज मैं आपकी क्या सहायता कर सकता हूँ?';
    } else {
      greeting = 'Hello! I am your NTTF Library AI Assistant. How can I help you today?';
    }
    _messages.add(ChatMessage(
      text: greeting,
      isUser: false,
      timestamp: DateTime.now(),
    ));
    notifyListeners();
  }

  void setLanguage(String lang) {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    await _aiService.setBaseUrl(url);
    _serverUrl = url;
    await checkStatus();
    notifyListeners();
  }

  Future<void> checkStatus() async {
    _isOnline = await _aiService.checkServerOnline();
    notifyListeners();
  }

  Future<void> sendMessage(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;

    // Add user message
    _messages.add(ChatMessage(
      text: query,
      isUser: true,
      timestamp: DateTime.now(),
    ));
    _isTyping = true;
    notifyListeners();

    // Call Python backend
    final reply = await _aiService.sendMessage(query, language: _language);

    _isTyping = false;
    _messages.add(ChatMessage(
      text: reply,
      isUser: false,
      timestamp: DateTime.now(),
    ));
    _isOnline = true;
    notifyListeners();
  }

  Future<void> clearChat() async {
    _messages.clear();
    await _aiService.resetConversation();
    _addInitialGreeting();
  }
}
