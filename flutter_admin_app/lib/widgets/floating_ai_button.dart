import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ai_assistant_provider.dart';
import '../theme/app_theme.dart';

class FloatingAiButton extends StatelessWidget {
  const FloatingAiButton({super.key});

  @override
  Widget build(BuildContext context) {
    final aiProvider = context.watch<AiAssistantProvider>();
    final isOnline = aiProvider.isOnline;
    final isDark = AppTheme.isDark(context);

    return FloatingActionButton(
      onPressed: () {
        Navigator.pushNamed(context, '/ai-assistant');
      },
      backgroundColor: AppTheme.accentBlue(context),
      elevation: isDark ? 2 : 6,
      shape: const CircleBorder(),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 28),
          if (isOnline)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.cardSurface(context),
                    width: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
