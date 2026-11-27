import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/settlement_model.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../auth/presentation/auth_controller.dart';

final settlementPreviewProvider =
    FutureProvider.family.autoDispose<SettlementModel, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getSettlementPreview(id);
});

class SettlementPage extends ConsumerWidget {
  const SettlementPage({super.key, required this.mandalId});
  final String mandalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settlementAsync = ref.watch(settlementPreviewProvider(mandalId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Final Settlement (સમાપ્તિ વહેંચણી)'),
      ),
      body: settlementAsync.when(
        data: (settlement) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Info Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softGold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentGold.withOpacity(0.6)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.pie_chart, color: AppTheme.accentGold, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'At the end of the 3 to 5-year mandal, total accumulated capital and loan interest is divided proportionally by unit count (names).',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Pool Breakdown Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mandal Final Fund Summary',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      _row('Total Capital Collected', '₹${settlement.totalContributionsCollected.toInt()}'),
                      _row('Total Loan Interest Earned', '+ ₹${settlement.totalInterestEarned.toInt()}', isGreen: true),
                      _row('Mandal Stationary & Expenses', '- ₹${settlement.totalExpenses.toInt()}', isRed: true),
                      const Divider(height: 20),
                      _row('Net Distributable Pool', '₹${settlement.netPoolBalance.toInt()}', isBold: true),
                      _row('Total Active Units (Names)', '${settlement.totalActiveUnits} Shares', isBold: true),
                      const Divider(height: 20),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.lightGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Dividend Payout Per Name:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              '₹${settlement.dividendPerUnit.toInt()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Individual Member Payouts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              ...settlement.payouts.map((payout) {
                final authState = ref.watch(authProvider);
                final isMe = authState.user != null &&
                    payout.memberName.toLowerCase() ==
                        authState.user!.name.toLowerCase();
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                payout.memberName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isMe ? AppTheme.primaryGreen : AppTheme.textDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${payout.unitsCount} Names (${payout.unitsCount} ભાગ)',
                                style: TextStyle(
                                  color: Colors.blue.shade800,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Gross Share: ₹${payout.grossDividendShare.toInt()}', style: const TextStyle(fontSize: 12)),
                            if (payout.unpaidLoanPrincipal > 0)
                              Text(
                                'Less Loan: -₹${payout.unpaidLoanPrincipal.toInt()}',
                                style: const TextStyle(fontSize: 12, color: AppTheme.alertRed, fontWeight: FontWeight.bold),
                              )
                            else
                              const Text('No Loan Dues', style: TextStyle(fontSize: 12, color: Colors.green)),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Net Cash Payout:', style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(
                              '₹${payout.netPayout.toInt()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _row(String label, String value, {bool isGreen = false, bool isRed = false, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontSize: 13,
              color: isGreen
                  ? Colors.green.shade700
                  : isRed
                      ? AppTheme.alertRed
                      : AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
