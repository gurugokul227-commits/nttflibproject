import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../providers/ai_assistant_provider.dart';
import '../theme/app_theme.dart';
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
    final isDark = AppTheme.isDark(context);
    final headerBg = AppTheme.secondaryBg(context);
    final cardBg = AppTheme.cardSurface(context);
    final elevatedBg = AppTheme.elevatedSurface(context);
    final headingColor = AppTheme.headingText(context);
    final subColor = AppTheme.secondaryText(context);
    final borderColor = AppTheme.borderSubtle(context);
    final accent = AppTheme.accentBlue(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy_rounded, color: accent, size: 22),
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
            dropdownColor: elevatedBg,
            underline: const SizedBox(),
            icon: Icon(Icons.arrow_drop_down, color: accent),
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
            icon: Icon(Icons.delete_sweep_outlined, color: subColor),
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
            color: headerBg,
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
                      color: isDark ? elevatedBg : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Text(
                      suggestion,
                      style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                );
              },
            ),
          ),
          Divider(height: 1, color: borderColor),

          // Chat Messages List
          Expanded(
            child: messages.isEmpty
                ? Center(child: CircularProgressIndicator(color: accent))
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
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 12,
                          width: 12,
                          child: CircularProgressIndicator(strokeWidth: 2, color: accent),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Assistant is typing...',
                          style: TextStyle(color: subColor, fontSize: 12, fontStyle: FontStyle.italic),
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
            decoration: BoxDecoration(
              color: headerBg,
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      style: TextStyle(color: headingColor, fontSize: 14),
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
                          borderSide: BorderSide(color: borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: borderColor),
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
                      decoration: BoxDecoration(
                        color: accent,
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
    final isDark = AppTheme.isDark(context);
    final bubbleBg = msg.isUser ? AppTheme.accentBlue(context) : AppTheme.cardSurface(context);
    final borderColor = AppTheme.borderSubtle(context);
    final textColor = msg.isUser ? Colors.white : AppTheme.headingText(context);
    final timeColor = msg.isUser ? Colors.white70 : AppTheme.secondaryText(context);

    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bubbleBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 16),
          ),
          border: msg.isUser ? null : Border.all(color: borderColor),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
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
                color: textColor,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                color: timeColor,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
