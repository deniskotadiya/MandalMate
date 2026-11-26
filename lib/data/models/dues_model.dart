import 'loan_model.dart';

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
  });

  factory MemberDuesModel.fromJson(Map<String, dynamic> json) {
    return MemberDuesModel(
      memberId: json['memberId'] as String,
      memberName: json['memberName'] as String,
      unitsCount: json['unitsCount'] as int,
      baseAmount: (json['baseAmount'] as num).toDouble(),
      multiplier: json['multiplier'] as int? ?? 1,
      contributionDue: (json['contributionDue'] as num).toDouble(),
      activeLoans: (json['activeLoans'] as List<dynamic>? ?? [])
          .map((e) => LoanModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalLoanInterestDue: (json['totalLoanInterestDue'] as num).toDouble(),
      totalDueThisMonth: (json['totalDueThisMonth'] as num).toDouble(),
      nextMeetingDate: DateTime.parse(json['nextMeetingDate'] as String),
      meetingNotice: json['meetingNotice'] as String?,
      isDoubleMonth: json['isDoubleMonth'] as bool? ?? false,
      hasPaidThisMonth: json['hasPaidThisMonth'] as bool? ?? false,
    );
  }
}
