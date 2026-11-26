import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/notification_model.dart';

class NotificationsNotifier extends StateNotifier<List<NotificationModel>> {
  NotificationsNotifier()
      : super([
          NotificationModel(
            id: 'notif-1',
            mandalId: 'mandal-1',
            title: '⚠️ Meeting Date Rescheduled',
            message: 'Admin Denis rescheduled collection meeting to 10 Dec 2026. Please be on time.',
            type: 'DATE_CHANGED',
            createdAt: DateTime.now().subtract(const Duration(hours: 3)),
            isRead: false,
          ),
          NotificationModel(
            id: 'notif-2',
            mandalId: 'mandal-1',
            title: '💡 Loan Disbursed to Member',
            message: '₹50,000 need-based loan disbursed at 1.5% monthly interest to Bhavin Shah.',
            type: 'LOAN_DISBURSED',
            createdAt: DateTime.now().subtract(const Duration(days: 1)),
            isRead: false,
          ),
          NotificationModel(
            id: 'notif-3',
            mandalId: 'mandal-1',
            title: '✅ Monthly Collection Recorded',
            message: '₹5,000 contribution + ₹300 interest payment recorded for Denis Patel.',
            type: 'PAYMENT_COLLECTED',
            createdAt: DateTime.now().subtract(const Duration(days: 2)),
            isRead: true,
          ),
        ]);

  void addNotification({
    required String mandalId,
    required String title,
    required String message,
    required String type,
  }) {
    final newNotif = NotificationModel(
      id: 'notif-${DateTime.now().millisecondsSinceEpoch}',
      mandalId: mandalId,
      title: title,
      message: message,
      type: type,
      createdAt: DateTime.now(),
      isRead: false,
    );
    state = [newNotif, ...state];
  }

  void markAllAsRead() {
    state = state.map((n) => n.copyWith(isRead: true)).toList();
  }

  void markAsRead(String id) {
    state = state.map((n) => n.id == id ? n.copyWith(isRead: true) : n).toList();
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, List<NotificationModel>>((ref) {
  return NotificationsNotifier();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationsProvider);
  return notifs.where((n) => !n.isRead).length;
});
