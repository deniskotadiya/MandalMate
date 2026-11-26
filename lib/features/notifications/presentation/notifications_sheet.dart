import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../data/notifications_provider.dart';

class NotificationsSheet extends ConsumerWidget {
  const NotificationsSheet({super.key});

  static void show(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppTheme.darkBg : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const NotificationsSheet(),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'DATE_CHANGED':
        return Icons.edit_calendar;
      case 'DOUBLE_AMOUNT':
        return Icons.stars;
      case 'INTEREST_CHANGED':
        return Icons.percent;
      case 'LOAN_DISBURSED':
        return Icons.payments_outlined;
      case 'PAYMENT_COLLECTED':
        return Icons.check_circle_outline;
      case 'SETTLEMENT':
        return Icons.pie_chart_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _colorForType(String type, bool isDark) {
    switch (type) {
      case 'DATE_CHANGED':
        return isDark ? const Color(0xFFFB923C) : Colors.orange.shade800;
      case 'DOUBLE_AMOUNT':
        return isDark ? const Color(0xFFFBBF24) : AppTheme.accentGold;
      case 'LOAN_DISBURSED':
        return isDark ? const Color(0xFF60A5FA) : Colors.blue.shade700;
      case 'PAYMENT_COLLECTED':
        return isDark ? const Color(0xFF4ADE80) : AppTheme.primaryGreen;
      default:
        return isDark ? const Color(0xFF4ADE80) : AppTheme.primaryGreen;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkBg : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2B4D40) : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),

              // Header with guaranteed NO overflow
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Notifications (સૂચનાઓ)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: isDark ? Colors.white : AppTheme.textDark,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (unreadCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.alertRed,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$unreadCount new',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: isDark ? const Color(0xFF4ADE80) : AppTheme.primaryGreen,
                      ),
                      onPressed: () {
                        ref.read(notificationsProvider.notifier).markAllAsRead();
                      },
                      child: const Text(
                        'Mark all read',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Divider(
                height: 1,
                color: isDark ? const Color(0xFF26473B) : const Color(0xFFE5E7EB),
              ),

              // Notifications List
              Expanded(
                child: notifications.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.notifications_none_outlined,
                              size: 48,
                              color: isDark ? const Color(0xFF6B7280) : Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No notifications yet (કોઈ નવી સૂચના નથી)',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: notifications.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final notif = notifications[idx];
                          final color = _colorForType(notif.type, isDark);
                          final icon = _iconForType(notif.type);
                          final timeStr = DateFormat('dd MMM, hh:mm a').format(notif.createdAt);

                          final cardBg = isDark
                              ? (notif.isRead ? AppTheme.darkCard : const Color(0xFF132E23))
                              : (notif.isRead ? Colors.white : const Color(0xFFF0FDF4));

                          final cardBorderColor = isDark
                              ? (notif.isRead ? const Color(0xFF26473B) : AppTheme.primaryGreen.withOpacity(0.6))
                              : (notif.isRead ? const Color(0xFFE5E7EB) : AppTheme.primaryGreen.withOpacity(0.35));

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: cardBorderColor,
                                width: notif.isRead ? 0.8 : 1.2,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor: color.withOpacity(isDark ? 0.22 : 0.12),
                                  child: Icon(icon, color: color, size: 20),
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
                                              notif.title,
                                              style: TextStyle(
                                                fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.bold,
                                                fontSize: 14,
                                                color: isDark ? Colors.white : AppTheme.textDark,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (!notif.isRead) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              width: 7,
                                              height: 7,
                                              decoration: BoxDecoration(
                                                color: isDark ? const Color(0xFF4ADE80) : AppTheme.primaryGreen,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        notif.message,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          height: 1.35,
                                          color: isDark
                                              ? (notif.isRead ? const Color(0xFF9CA3AF) : const Color(0xFFE5E7EB))
                                              : (notif.isRead ? const Color(0xFF4B5563) : AppTheme.textDark),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        timeStr,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark ? const Color(0xFF6B7280) : AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
