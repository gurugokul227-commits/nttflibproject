import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../providers/ai_assistant_provider.dart';
import '../widgets/custom_nav_drawer.dart';

class LibraryAiAssistantScreen extends StatefulWidget {
  const LibraryAiAssistantScreen({super.key});

  @override
  State<LibraryAiAssistantScreen> createState() => _LibraryAiAssistantScreenState();
}

class _LibraryAiAssistantScreenState extends State<LibraryAiAssistantScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  final List<String> _quickSuggestions = [
    'How to add book?',
    'Tell me about NTTF',
    'Explain CP08 course',
    'How to upload master file?',
    'How to add sub admin?',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend([String? presetQuery]) async {
    final query = presetQuery ?? _inputController.text.trim();
    if (query.isEmpty) return;

    if (presetQuery == null) {
      _inputController.clear();
    }
    FocusScope.of(context).unfocus();

    final aiProv = context.read<AiAssistantProvider>();
    _scrollToBottom();
    await aiProv.sendMessage(query);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final aiProv = context.watch<AiAssistantProvider>();
    final messages = aiProv.messages;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppConstants.royalBlue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.smart_toy_rounded, color: AppConstants.royalBlue, size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Library AI Assistant',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: aiProv.isOnline ? AppConstants.statusGreen : AppConstants.statusYellow,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      aiProv.isOnline ? 'Online (Flask API)' : 'Connecting...',
                      style: TextStyle(
                        color: aiProv.isOnline ? AppConstants.statusGreen : AppConstants.statusYellow,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Language Switcher Dropdown
          DropdownButton<String>(
            value: aiProv.language,
            underline: const SizedBox(),
            icon: const Icon(Icons.arrow_drop_down, color: AppConstants.royalBlue),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('EN', style: TextStyle(fontWeight: FontWeight.bold))),
              DropdownMenuItem(value: 'kn', child: Text('ಕನ್ನ', style: TextStyle(fontWeight: FontWeight.bold))),
              DropdownMenuItem(value: 'hi', child: Text('हिंदी', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            onChanged: (val) {
              if (val != null) aiProv.setLanguage(val);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined, color: AppConstants.textMuted),
            tooltip: 'Clear Chat',
            onPressed: () async {
              await aiProv.clearChat();
            },
          ),
        ],
      ),
      drawer: const CustomNavDrawer(currentRoute: '/ai-assistant'),
      body: Column(
        children: [
          // Quick Questions Suggestions Ribbon
          Container(
            height: 44,
            color: Colors.white,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              itemCount: _quickSuggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final suggestion = _quickSuggestions[i];
                return GestureDetector(
                  onTap: () => _handleSend(suggestion),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      suggestion,
                      style: const TextStyle(color: AppConstants.royalBlue, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Chat Messages List
          Expanded(
            child: messages.isEmpty
                ? const Center(child: CircularProgressIndicator(color: AppConstants.royalBlue))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    itemCount: messages.length,
                    itemBuilder: (ctx, i) {
                      final msg = messages[i];
                      return _buildMessageBubble(msg);
                    },
                  ),
          ),

          // Typing Indicator
          if (aiProv.isTyping)
            Padding(
              padding: const EdgeInsets.only(left: 18, bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 12,
                          width: 12,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppConstants.royalBlue),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Assistant is typing...',
                          style: TextStyle(color: AppConstants.textMuted, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Message Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _handleSend(),
                      decoration: InputDecoration(
                        hintText: aiProv.language == 'kn'
                            ? 'ನಿಮ್ಮ ಪ್ರಶ್ನೆಯನ್ನು ಇಲ್ಲಿ ಟೈಪ್ ಮಾಡಿ...'
                            : aiProv.language == 'hi'
                                ? 'अपना प्रश्न यहाँ लिखें...'
                                : 'Ask about books, courses, NTTF guidelines...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _handleSend(),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: AppConstants.royalBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final timeStr = DateFormat('h:mm a').format(msg.timestamp);

    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: msg.isUser ? AppConstants.royalBlue : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 16),
          ),
          border: msg.isUser ? null : Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: TextStyle(
                color: msg.isUser ? Colors.white : AppConstants.textDark,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                color: msg.isUser ? Colors.white70 : AppConstants.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
