class NotificationModel {
  final String id;
  final String mandalId;
  final String title;
  final String message;
  final String type; // 'DATE_CHANGED', 'DOUBLE_AMOUNT', 'INTEREST_CHANGED', 'PAYMENT_COLLECTED', 'LOAN_DISBURSED', 'SETTLEMENT'
  final DateTime createdAt;
  final bool isRead;

  const NotificationModel({
    required this.id,
    required this.mandalId,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      mandalId: mandalId,
      title: title,
      message: message,
      type: type,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
