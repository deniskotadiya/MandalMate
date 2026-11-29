import 'loan_model.dart';
import 'payment_model.dart';

class MemberDuesModel {
  final String memberId;
  final String memberName;
  final int unitsCount;
  final double baseAmount;
  final int multiplier; // 1 or 2
  final double contributionDue;
  final List<LoanModel> activeLoans;
  final double totalLoanInterestDue;
  final double totalDueThisMonth;
  final DateTime nextMeetingDate;
  final String? meetingNotice;
  final bool isDoubleMonth;
  final bool hasPaidThisMonth;
  final List<PaymentModel> paymentHistory;

  const MemberDuesModel({
    required this.memberId,
    required this.memberName,
    required this.unitsCount,
    required this.baseAmount,
    required this.multiplier,
    required this.contributionDue,
    required this.activeLoans,
    required this.totalLoanInterestDue,
    required this.totalDueThisMonth,
    required this.nextMeetingDate,
    this.meetingNotice,
    required this.isDoubleMonth,
    this.hasPaidThisMonth = false,
    this.paymentHistory = const [],
  });

  factory MemberDuesModel.fromJson(Map<String, dynamic> json) {
    final contrib = (json['contributionDue'] as num?)?.toDouble() ?? 0.0;
    final interest = (json['totalLoanInterestDue'] as num?)?.toDouble() ??
        (json['loanInterestDue'] as num?)?.toDouble() ??
        0.0;
    final total = (json['totalDueThisMonth'] as num?)?.toDouble() ?? (contrib + interest);
    final nextDate = json['nextMeetingDate'] as String? ?? DateTime.now().toIso8601String();

    return MemberDuesModel(
      memberId: json['memberId'] as String? ?? '',
      memberName: json['memberName'] as String? ?? 'Member',
      unitsCount: json['unitsCount'] as int? ?? 1,
      baseAmount: (json['baseAmount'] as num?)?.toDouble() ??
          (json['baseAmountPerUnit'] as num?)?.toDouble() ??
          1000.0,
      multiplier: json['multiplier'] as int? ?? 1,
      contributionDue: contrib,
      activeLoans: (json['activeLoans'] as List<dynamic>? ?? [])
          .map((e) => LoanModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      paymentHistory: (json['paymentHistory'] as List<dynamic>? ?? json['payments'] as List<dynamic>? ?? [])
          .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalLoanInterestDue: interest,
      totalDueThisMonth: total,
      nextMeetingDate: DateTime.parse(nextDate),
      meetingNotice: json['meetingNotice'] as String?,
      isDoubleMonth: json['isDoubleMonth'] as bool? ?? ((json['multiplier'] as int? ?? 1) >= 2),
      hasPaidThisMonth: json['hasPaidThisMonth'] as bool? ?? false,
    );
  }
}
