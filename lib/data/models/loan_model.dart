class LoanModel {
  final String id;
  final String mandalId;
  final String memberId;
  final String memberName;
  final double originalPrincipal;
  final double remainingPrincipal;
  final double monthlyInterestRate; // e.g. 1.5%
  final DateTime disbursedDate;
  final String status; // 'ACTIVE', 'PAID_OFF'
  final double totalInterestPaid;
  final bool deductUpfrontInterest;
  final double upfrontInterestDeducted;
  final double netDisbursedAmount;
  final int? disbursedCycleNumber;

  const LoanModel({
    required this.id,
    required this.mandalId,
    required this.memberId,
    required this.memberName,
    required this.originalPrincipal,
    required this.remainingPrincipal,
    required this.monthlyInterestRate,
    required this.disbursedDate,
    this.status = 'ACTIVE',
    this.totalInterestPaid = 0.0,
    this.deductUpfrontInterest = true,
    this.upfrontInterestDeducted = 0.0,
    double? netDisbursedAmount,
    this.disbursedCycleNumber,
  }) : netDisbursedAmount = netDisbursedAmount ?? (originalPrincipal - upfrontInterestDeducted);

  // Calculate monthly interest strictly on remaining principal
  double get currentMonthlyInterest => (remainingPrincipal * (monthlyInterestRate / 100.0));

  // Actual cash handed to the member in hand
  double get inHandAmount => deductUpfrontInterest ? (originalPrincipal - upfrontInterestDeducted) : originalPrincipal;

  factory LoanModel.fromJson(Map<String, dynamic> json) {
    final orig = (json['originalPrincipal'] as num).toDouble();
    final rate = (json['monthlyInterestRate'] as num).toDouble();
    final deductUpfront = json['deductUpfrontInterest'] as bool? ?? true;
    final upfront = (json['upfrontInterestDeducted'] as num?)?.toDouble() ??
        (json['upfrontInterest'] as num?)?.toDouble() ??
        (deduptUpfrontCalc(deductUpfront, orig, rate));
    final netDisbursed = (json['netDisbursedAmount'] as num?)?.toDouble() ?? (orig - upfront);

    return LoanModel(
      id: json['id'] as String,
      mandalId: json['mandalId'] as String,
      memberId: json['memberId'] as String,
      memberName: json['memberName'] as String,
      originalPrincipal: orig,
      remainingPrincipal: (json['remainingPrincipal'] as num).toDouble(),
      monthlyInterestRate: rate,
      disbursedDate: DateTime.parse(json['disbursedDate'] as String),
      status: json['status'] as String? ?? 'ACTIVE',
      totalInterestPaid: (json['totalInterestPaid'] as num?)?.toDouble() ?? 0.0,
      deductUpfrontInterest: deductUpfront,
      upfrontInterestDeducted: upfront,
      netDisbursedAmount: netDisbursed,
      disbursedCycleNumber: json['disbursedCycleNumber'] as int?,
    );
  }

  static double deduptUpfrontCalc(bool deduct, double principal, double rate) {
    if (!deduct) return 0.0;
    return (principal * (rate / 100.0)).roundToDouble();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mandalId': mandalId,
        'memberId': memberId,
        'memberName': memberName,
        'originalPrincipal': originalPrincipal,
        'remainingPrincipal': remainingPrincipal,
        'monthlyInterestRate': monthlyInterestRate,
        'disbursedDate': disbursedDate.toIso8601String(),
        'status': status,
        'totalInterestPaid': totalInterestPaid,
        'deductUpfrontInterest': deductUpfrontInterest,
        'upfrontInterestDeducted': upfrontInterestDeducted,
        'netDisbursedAmount': netDisbursedAmount,
        'disbursedCycleNumber': disbursedCycleNumber,
      };

  LoanModel copyWith({
    double? remainingPrincipal,
    double? totalInterestPaid,
    String? status,
    bool? deductUpfrontInterest,
    double? upfrontInterestDeducted,
    double? netDisbursedAmount,
    int? disbursedCycleNumber,
  }) {
    return LoanModel(
      id: id,
      mandalId: mandalId,
      memberId: memberId,
      memberName: memberName,
      originalPrincipal: originalPrincipal,
      remainingPrincipal: remainingPrincipal ?? this.remainingPrincipal,
      monthlyInterestRate: monthlyInterestRate,
      disbursedDate: disbursedDate,
      status: status ?? this.status,
      totalInterestPaid: totalInterestPaid ?? this.totalInterestPaid,
      deductUpfrontInterest: deductUpfrontInterest ?? this.deductUpfrontInterest,
      upfrontInterestDeducted: upfrontInterestDeducted ?? this.upfrontInterestDeducted,
      netDisbursedAmount: netDisbursedAmount ?? this.netDisbursedAmount,
      disbursedCycleNumber: disbursedCycleNumber ?? this.disbursedCycleNumber,
    );
  }
}
