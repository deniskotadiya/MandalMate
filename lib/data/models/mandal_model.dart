class MandalModel {
  final String id;
  final String name;
  final String creatorUserId;
  final double baseUnitAmount; // e.g. 1000
  final double monthlyInterestRate; // e.g. 1.5% - editable on creation
  final int defaultMeetingDay; // e.g. 10
  final String inviteCode;
  final String status; // 'ACTIVE', 'COMPLETED'
  final int totalUnits;
  final int memberCount;
  final double totalPoolCollected;
  final double totalActiveLoans;
  final double totalInterestEarned;
  final bool isOngoing; // True if mandal was already running before joining app
  final String? startedAt; // Creation / start date for ongoing mandals
  final int currentCycleNumber;
  final double previousCollectedPool;
  final double previousInterestEarned;

  const MandalModel({
    required this.id,
    required this.name,
    required this.creatorUserId,
    this.baseUnitAmount = 1000.0,
    this.monthlyInterestRate = 1.5,
    this.defaultMeetingDay = 10,
    required this.inviteCode,
    this.status = 'ACTIVE',
    this.totalUnits = 0,
    this.memberCount = 0,
    this.totalPoolCollected = 0.0,
    this.totalActiveLoans = 0.0,
    this.totalInterestEarned = 0.0,
    this.isOngoing = false,
    this.startedAt,
    this.currentCycleNumber = 1,
    this.previousCollectedPool = 0.0,
    this.previousInterestEarned = 0.0,
  });

  double get cashInHand => (totalPoolCollected + totalInterestEarned) - totalActiveLoans;

  factory MandalModel.fromJson(Map<String, dynamic> json) {
    return MandalModel(
      id: json['id'] as String,
      name: json['name'] as String,
      creatorUserId: json['creatorUserId'] as String,
      baseUnitAmount: (json['baseUnitAmount'] as num?)?.toDouble() ?? 1000.0,
      monthlyInterestRate: (json['monthlyInterestRate'] as num?)?.toDouble() ?? 1.5,
      defaultMeetingDay: json['defaultMeetingDay'] as int? ?? 10,
      inviteCode: json['inviteCode'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      totalUnits: json['totalUnits'] as int? ?? 0,
      memberCount: json['memberCount'] as int? ?? 0,
      totalPoolCollected: (json['totalPoolCollected'] as num?)?.toDouble() ?? 0.0,
      totalActiveLoans: (json['totalActiveLoans'] as num?)?.toDouble() ?? 0.0,
      totalInterestEarned: (json['totalInterestEarned'] as num?)?.toDouble() ?? 0.0,
      isOngoing: json['isOngoing'] as bool? ?? false,
      startedAt: json['startedAt'] as String?,
      currentCycleNumber: json['currentCycleNumber'] as int? ?? 1,
      previousCollectedPool: (json['previousCollectedPool'] as num?)?.toDouble() ?? 0.0,
      previousInterestEarned: (json['previousInterestEarned'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'creatorUserId': creatorUserId,
        'baseUnitAmount': baseUnitAmount,
        'monthlyInterestRate': monthlyInterestRate,
        'defaultMeetingDay': defaultMeetingDay,
        'inviteCode': inviteCode,
        'status': status,
        'totalUnits': totalUnits,
        'memberCount': memberCount,
        'totalPoolCollected': totalPoolCollected,
        'totalActiveLoans': totalActiveLoans,
        'totalInterestEarned': totalInterestEarned,
        'isOngoing': isOngoing,
        'startedAt': startedAt,
        'currentCycleNumber': currentCycleNumber,
        'previousCollectedPool': previousCollectedPool,
        'previousInterestEarned': previousInterestEarned,
      };

  MandalModel copyWith({
    String? name,
    double? baseUnitAmount,
    double? monthlyInterestRate,
    int? defaultMeetingDay,
    int? totalUnits,
    int? memberCount,
    double? totalPoolCollected,
    double? totalActiveLoans,
    double? totalInterestEarned,
    String? status,
    bool? isOngoing,
    String? startedAt,
    int? currentCycleNumber,
    double? previousCollectedPool,
    double? previousInterestEarned,
  }) {
    return MandalModel(
      id: id,
      name: name ?? this.name,
      creatorUserId: creatorUserId,
      baseUnitAmount: baseUnitAmount ?? this.baseUnitAmount,
      monthlyInterestRate: monthlyInterestRate ?? this.monthlyInterestRate,
      defaultMeetingDay: defaultMeetingDay ?? this.defaultMeetingDay,
      inviteCode: inviteCode,
      status: status ?? this.status,
      totalUnits: totalUnits ?? this.totalUnits,
      memberCount: memberCount ?? this.memberCount,
      totalPoolCollected: totalPoolCollected ?? this.totalPoolCollected,
      totalActiveLoans: totalActiveLoans ?? this.totalActiveLoans,
      totalInterestEarned: totalInterestEarned ?? this.totalInterestEarned,
      isOngoing: isOngoing ?? this.isOngoing,
      startedAt: startedAt ?? this.startedAt,
      currentCycleNumber: currentCycleNumber ?? this.currentCycleNumber,
      previousCollectedPool: previousCollectedPool ?? this.previousCollectedPool,
      previousInterestEarned: previousInterestEarned ?? this.previousInterestEarned,
    );
  }
}
