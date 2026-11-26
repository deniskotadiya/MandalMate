class MemberSettlementPayout {
  final String memberId;
  final String memberName;
  final int unitsCount;
  final double totalCapitalContributed;
  final double grossDividendShare; // (Dividend Per Unit * Units)
  final double unpaidLoanPrincipal;
  final double netPayout; // grossDividendShare - unpaidLoanPrincipal

  const MemberSettlementPayout({
    required this.memberId,
    required this.memberName,
    required this.unitsCount,
    required this.totalCapitalContributed,
    required this.grossDividendShare,
    required this.unpaidLoanPrincipal,
    required this.netPayout,
  });

  factory MemberSettlementPayout.fromJson(Map<String, dynamic> json) {
    return MemberSettlementPayout(
      memberId: json['memberId'] as String,
      memberName: json['memberName'] as String,
      unitsCount: json['unitsCount'] as int,
      totalCapitalContributed: (json['totalCapitalContributed'] as num).toDouble(),
      grossDividendShare: (json['grossDividendShare'] as num).toDouble(),
      unpaidLoanPrincipal: (json['unpaidLoanPrincipal'] as num).toDouble(),
      netPayout: (json['netPayout'] as num).toDouble(),
    );
  }
}

class SettlementModel {
  final String mandalId;
  final String mandalName;
  final double totalContributionsCollected;
  final double totalInterestEarned;
  final double totalExpenses;
  final double netPoolBalance;
  final int totalActiveUnits;
  final double dividendPerUnit;
  final List<MemberSettlementPayout> payouts;

  const SettlementModel({
    required this.mandalId,
    required this.mandalName,
    required this.totalContributionsCollected,
    required this.totalInterestEarned,
    this.totalExpenses = 0.0,
    required this.netPoolBalance,
    required this.totalActiveUnits,
    required this.dividendPerUnit,
    required this.payouts,
  });

  factory SettlementModel.fromJson(Map<String, dynamic> json) {
    return SettlementModel(
      mandalId: json['mandalId'] as String,
      mandalName: json['mandalName'] as String,
      totalContributionsCollected: (json['totalContributionsCollected'] as num).toDouble(),
      totalInterestEarned: (json['totalInterestEarned'] as num).toDouble(),
      totalExpenses: (json['totalExpenses'] as num?)?.toDouble() ?? 0.0,
      netPoolBalance: (json['netPoolBalance'] as num).toDouble(),
      totalActiveUnits: json['totalActiveUnits'] as int,
      dividendPerUnit: (json['dividendPerUnit'] as num).toDouble(),
      payouts: (json['payouts'] as List<dynamic>)
          .map((e) => MemberSettlementPayout.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
