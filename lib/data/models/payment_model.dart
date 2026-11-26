class PaymentModel {
  final String id;
  final String cycleId;
  final String memberId;
  final String memberName;
  final int unitsCount;
  final double contributionAmount;
  final double loanInterestAmount;
  final double loanPrincipalRepaid;
  final String paymentMode; // 'CASH', 'UPI', 'BANK_TRANSFER'
  final String status; // 'PAID', 'PARTIAL', 'PENDING'
  final DateTime recordedAt;
  final String? remarks;

  const PaymentModel({
    required this.id,
    required this.cycleId,
    required this.memberId,
    required this.memberName,
    required this.unitsCount,
    required this.contributionAmount,
    this.loanInterestAmount = 0.0,
    this.loanPrincipalRepaid = 0.0,
    this.paymentMode = 'CASH',
    this.status = 'PAID',
    required this.recordedAt,
    this.remarks,
  });

  double get totalPaid => contributionAmount + loanInterestAmount + loanPrincipalRepaid;

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'] as String,
      cycleId: json['cycleId'] as String,
      memberId: json['memberId'] as String,
      memberName: json['memberName'] as String,
      unitsCount: json['unitsCount'] as int? ?? 1,
      contributionAmount: (json['contributionAmount'] as num).toDouble(),
      loanInterestAmount: (json['loanInterestAmount'] as num?)?.toDouble() ?? 0.0,
      loanPrincipalRepaid: (json['loanPrincipalRepaid'] as num?)?.toDouble() ?? 0.0,
      paymentMode: json['paymentMode'] as String? ?? 'CASH',
      status: json['status'] as String? ?? 'PAID',
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      remarks: json['remarks'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cycleId': cycleId,
        'memberId': memberId,
        'memberName': memberName,
        'unitsCount': unitsCount,
        'contributionAmount': contributionAmount,
        'loanInterestAmount': loanInterestAmount,
        'loanPrincipalRepaid': loanPrincipalRepaid,
        'paymentMode': paymentMode,
        'status': status,
        'recordedAt': recordedAt.toIso8601String(),
        'remarks': remarks,
      };
}
