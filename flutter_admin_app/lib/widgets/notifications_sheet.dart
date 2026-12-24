import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import '../models/notification_item.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'confirm_dialog.dart';

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const NotificationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    final isDark = AppTheme.isDark(context);
    final sheetBg = isDark ? AppConstants.darkCard : Colors.white;
    final cardBg = isDark ? AppConstants.darkElevated : const Color(0xFFF8FAFC);
    final cardBorder = AppTheme.borderSubtle(context);
    final textColor = AppTheme.headingText(context);
    final subTextColor = AppTheme.secondaryText(context);
    final dividerColor = AppTheme.borderSubtle(context);
    final accent = AppTheme.accentBlue(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: isDark ? Border(top: BorderSide(color: cardBorder)) : null,
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.notifications_active_rounded, color: accent, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Notifications & Alerts',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () async {
                    await firestoreService.markAllNotificationsRead();
                  },
                  child: Text(
                    'Mark read',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accent),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFEF4444)),
                  label: const Text(
                    'Clear all',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                  ),
                  onPressed: () async {
                    final confirm = await ConfirmDialog.show(
                      context,
                      title: 'Clear All Notifications?',
                      message: 'Are you sure you want to permanently clear all notifications?',
                    );
                    if (confirm) {
                      await firestoreService.clearAllNotifications();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('All notifications cleared.'),
                            backgroundColor: Color(0xFF10B981),
                          ),
                        );
                      }
                    }
                  },
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: dividerColor),

          // Notifications Stream
          Expanded(
            child: StreamBuilder<List<NotificationItem>>(
              stream: firestoreService.streamNotifications(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final notifs = snapshot.data ?? [];

                if (notifs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_none_rounded, size: 54, color: Colors.blue.shade200),
                        const SizedBox(height: 12),
                        Text(
                          'All caught up!',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No unread library notifications at this time.',
                          style: TextStyle(fontSize: 13, color: subTextColor),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = notifs[index];
                    final isDue = item.type.contains('due') || item.type.contains('overdue');
                    final isRequest = item.type.contains('request');

                    Color iconCol = accent;
                    Color iconBg = isDark ? accent.withValues(alpha: 0.16) : const Color(0xFFDBEAFE);
                    IconData icon = Icons.info_outline_rounded;

                    if (isDue) {
                      iconCol = AppTheme.errorText(context);
                      iconBg = AppTheme.errorBg(context);
                      icon = Icons.alarm_rounded;
                    } else if (isRequest) {
                      iconCol = AppTheme.accentOrange(context);
                      iconBg = isDark ? AppConstants.darkWarningBg : const Color(0xFFFFF7ED);
                      icon = Icons.mark_email_unread_rounded;
                    }

                    return InkWell(
                      onTap: () {
                        if (!item.isRead) {
                          firestoreService.markNotificationRead(item.id);
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: item.isRead ? cardBorder : accent.withValues(alpha: 0.6),
                            width: item.isRead ? 1.0 : 1.5,
                          ),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: iconBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(icon, color: iconCol, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                                            color: textColor,
                                          ),
                                        ),
                                      ),
                                      if (!item.isRead)
                                        Container(
                                          width: 7,
                                          height: 7,
                                          margin: const EdgeInsets.only(left: 6),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.message,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: subTextColor,
                                    ),
                                  ),
                                  if (item.timestamp.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      item.timestamp,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: subTextColor,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
