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
  });

  // Calculate monthly interest strictly on remaining principal
  double get currentMonthlyInterest => (remainingPrincipal * (monthlyInterestRate / 100.0));

  factory LoanModel.fromJson(Map<String, dynamic> json) {
    return LoanModel(
      id: json['id'] as String,
      mandalId: json['mandalId'] as String,
      memberId: json['memberId'] as String,
      memberName: json['memberName'] as String,
      originalPrincipal: (json['originalPrincipal'] as num).toDouble(),
      remainingPrincipal: (json['remainingPrincipal'] as num).toDouble(),
      monthlyInterestRate: (json['monthlyInterestRate'] as num).toDouble(),
      disbursedDate: DateTime.parse(json['disbursedDate'] as String),
      status: json['status'] as String? ?? 'ACTIVE',
      totalInterestPaid: (json['totalInterestPaid'] as num?)?.toDouble() ?? 0.0,
    );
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
      };

  LoanModel copyWith({
    double? remainingPrincipal,
    double? totalInterestPaid,
    String? status,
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
    );
  }
}
