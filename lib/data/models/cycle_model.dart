class CycleModel {
  final String id;
  final String mandalId;
  final int cycleNumber; // e.g. Month 1, 2, ...
  final int year;
  final int month;
  final DateTime meetingDate;
  final int multiplier; // 1 = regular, 2 = double submission advance
  final String status; // 'OPEN', 'COMPLETED'
  final String? notes; // e.g. "Meeting postponed due to festival" or "Double month"

  const CycleModel({
    required this.id,
    required this.mandalId,
    required this.cycleNumber,
    required this.year,
    required this.month,
    required this.meetingDate,
    this.multiplier = 1,
    this.status = 'OPEN',
    this.notes,
  });

  bool get isDoubleMonth => multiplier >= 2;

  factory CycleModel.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['meetingDate'] ?? json['scheduledDate']) as String? ?? DateTime.now().toIso8601String();
    final parsedDate = DateTime.parse(dateStr);

    return CycleModel(
      id: json['id'] as String? ?? 'cycle-1',
      mandalId: json['mandalId'] as String? ?? '',
      cycleNumber: json['cycleNumber'] as int? ?? 1,
      year: json['year'] as int? ?? parsedDate.year,
      month: json['month'] as int? ?? parsedDate.month,
      meetingDate: parsedDate,
      multiplier: json['multiplier'] as int? ?? 1,
      status: json['status'] as String? ?? 'OPEN',
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mandalId': mandalId,
        'cycleNumber': cycleNumber,
        'year': year,
        'month': month,
        'meetingDate': meetingDate.toIso8601String(),
        'multiplier': multiplier,
        'status': status,
        'notes': notes,
      };

  CycleModel copyWith({
    DateTime? meetingDate,
    int? multiplier,
    String? status,
    String? notes,
  }) {
    return CycleModel(
      id: id,
      mandalId: mandalId,
      cycleNumber: cycleNumber,
      year: year,
      month: month,
      meetingDate: meetingDate ?? this.meetingDate,
      multiplier: multiplier ?? this.multiplier,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }
}
