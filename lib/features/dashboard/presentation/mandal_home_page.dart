import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/mandal_model.dart';
import '../../../data/models/member_model.dart';
import '../../../data/models/cycle_model.dart';
import '../../../data/models/dues_model.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../auth/presentation/auth_controller.dart';

final mandalDetailsProvider =
    FutureProvider.family.autoDispose<MandalModel, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getMandalDetails(id);
});

final mandalMembersProvider =
    FutureProvider.family.autoDispose<List<MemberModel>, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getMembers(id);
});

final currentCycleProvider =
    FutureProvider.family.autoDispose<CycleModel, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getCurrentCycle(id);
});

final myDuesProvider =
    FutureProvider.family.autoDispose<MemberDuesModel, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getMyDues(id);
});

class MandalHomePage extends ConsumerStatefulWidget {
  const MandalHomePage({super.key, required this.mandalId});
  final String mandalId;

  @override
  ConsumerState<MandalHomePage> createState() => _MandalHomePageState();
}

class _MandalHomePageState extends ConsumerState<MandalHomePage> {
  int _selectedTab = 0; // 0 = Admin Panel, 1 = My Member Passbook

  @override
  Widget build(BuildContext context) {
    final mandalAsync = ref.watch(mandalDetailsProvider(widget.mandalId));
    final membersAsync = ref.watch(mandalMembersProvider(widget.mandalId));
    final cycleAsync = ref.watch(currentCycleProvider(widget.mandalId));
    final duesAsync = ref.watch(myDuesProvider(widget.mandalId));
    final authState = ref.watch(authProvider);

    return mandalAsync.when(
      data: (mandal) {
        final currentUserId = authState.user?.id ?? 'user-denis';
        final members = membersAsync.value ?? [];
        final currentUserMember = members.firstWhere(
          (m) => m.userId == currentUserId,
          orElse: () => const MemberModel(
            id: '',
            mandalId: '',
            userId: '',
            name: '',
            phoneNumber: '',
            unitsCount: 0,
            role: 'MEMBER',
          ),
        );

        final isAdmin = mandal.creatorUserId == currentUserId ||
            currentUserMember.role == 'ADMIN';
        final isMember = currentUserMember.unitsCount > 0;

        return Scaffold(
          appBar: AppBar(
            title: Text(mandal.name),
            actions: [
              // Copy Invite Code Pill
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: mandal.inviteCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Invite code "${mandal.inviteCode}" copied to clipboard!'),
                    ),
                  );
                },
                icon: const Icon(Icons.share, size: 16, color: Colors.white),
                label: Text(
                  mandal.inviteCode,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.18),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(width: 8),
            ],
            bottom: (isAdmin && isMember)
                ? PreferredSize(
                    preferredSize: const Size.fromHeight(48),
                    child: Container(
                      color: AppTheme.darkGreen,
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _selectedTab = 0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: _selectedTab == 0
                                          ? AppTheme.accentGold
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Admin Overview (વહીવટ)',
                                  style: TextStyle(
                                    color: _selectedTab == 0 ? Colors.white : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _selectedTab = 1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: _selectedTab == 1
                                          ? AppTheme.accentGold
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'My Passbook (${currentUserMember.unitsCount} Names)',
                                  style: TextStyle(
                                    color: _selectedTab == 1 ? Colors.white : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : null,
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.refresh(mandalDetailsProvider(widget.mandalId));
              ref.refresh(mandalMembersProvider(widget.mandalId));
              ref.refresh(currentCycleProvider(widget.mandalId));
              ref.refresh(myDuesProvider(widget.mandalId));
            },
            child: (isAdmin && !isMember)
                ? _buildAdminView(context, mandal, members, cycleAsync.value)
                : (!isAdmin && isMember)
                    ? _buildMemberView(context, duesAsync.value, cycleAsync.value)
                    : (_selectedTab == 0)
                        ? _buildAdminView(context, mandal, members, cycleAsync.value)
                        : _buildMemberView(context, duesAsync.value, cycleAsync.value),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Mandal')),
        body: Center(child: Text('Error loading mandal: $err')),
      ),
    );
  }

  // ================= ADMIN VIEW =================
  Widget _buildAdminView(
    BuildContext context,
    MandalModel mandal,
    List<MemberModel> members,
    CycleModel? cycle,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final meetingDateStr = cycle != null ? dateFormat.format(cycle.meetingDate) : 'Pending';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Meeting Notice & Alert Banner
        if (cycle != null && (cycle.isDoubleMonth || (cycle.notes != null && cycle.notes!.isNotEmpty)))
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.softGold,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.accentGold.withOpacity(0.6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.campaign, color: AppTheme.accentGold, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cycle.isDoubleMonth ? '⚠️ 2X DOUBLE COLLECTION MONTH' : 'NOTICE',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        cycle.notes ?? 'Double advance collection for festival month.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Financial Overview Metric Cards
        Row(
          children: [
            Expanded(
              child: _metricCard(
                title: 'Total Capital Pool',
                value: '₹${mandal.totalPoolCollected.toInt()}',
                color: AppTheme.primaryGreen,
                icon: Icons.savings,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                title: 'Active Loans Out',
                value: '₹${mandal.totalActiveLoans.toInt()}',
                color: Colors.orange.shade800,
                icon: Icons.request_quote,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _metricCard(
                title: 'Cash In Hand',
                value: '₹${mandal.cashInHand.toInt()}',
                color: Colors.teal.shade700,
                icon: Icons.account_balance_wallet,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                title: 'Interest Earned',
                value: '₹${mandal.totalInterestEarned.toInt()}',
                color: AppTheme.accentGold,
                icon: Icons.trending_up,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Upcoming Meeting Date & Reschedule Bar
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppTheme.lightGreen,
                  child: Icon(Icons.calendar_month, color: AppTheme.primaryGreen),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Current Collection Meeting',
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                      Text(
                        meetingDateStr,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      if (cycle?.isDoubleMonth == true)
                        const Text(
                          '2x Multiplier Active (Double Submission)',
                          style: TextStyle(fontSize: 11, color: Colors.deepOrange, fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.darkGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () async {
                    await context.push('/mandal/${mandal.id}/reschedule-cycle');
                    ref.refresh(currentCycleProvider(mandal.id));
                    ref.refresh(mandalDetailsProvider(mandal.id));
                  },
                  icon: const Icon(Icons.edit_calendar, size: 14),
                  label: const Text('Change Date', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Quick Actions Grid
        const Text(
          'Admin Actions (સંચાલન વિકલ્પો)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _actionButton(
                context,
                icon: Icons.payments,
                title: 'Record Payment\n(જમા લો)',
                color: AppTheme.primaryGreen,
                onTap: () async {
                  await context.push('/mandal/${mandal.id}/record-payment');
                  ref.refresh(mandalDetailsProvider(mandal.id));
                  ref.refresh(mandalMembersProvider(mandal.id));
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _actionButton(
                context,
                icon: Icons.money,
                title: 'Disburse Loan\n(ધિરાણ આપો)',
                color: Colors.blue.shade700,
                onTap: () async {
                  await context.push('/mandal/${mandal.id}/disburse-loan');
                  ref.refresh(mandalDetailsProvider(mandal.id));
                  ref.refresh(mandalMembersProvider(mandal.id));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _actionButton(
                context,
                icon: Icons.price_check,
                title: 'Repay Loan\n(વ્યાજ/મુદ્દલ જમા)',
                color: Colors.orange.shade800,
                onTap: () async {
                  await context.push('/mandal/${mandal.id}/repay-loan');
                  ref.refresh(mandalDetailsProvider(mandal.id));
                  ref.refresh(mandalMembersProvider(mandal.id));
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _actionButton(
                context,
                icon: Icons.pie_chart,
                title: 'Final Settlement\n(સમાપ્તિ વહેંચણી)',
                color: AppTheme.accentGold,
                onTap: () {
                  context.push('/mandal/${mandal.id}/settlement');
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Members & Contributions List
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Members (${members.length}) • ${mandal.totalUnits} Total Units',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              'Rate: ${mandal.monthlyInterestRate}% / mo',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ...members.map((member) {
          final isDenis = member.name.contains('Denis');
          final expectedContribution = member.unitsCount * mandal.baseUnitAmount * (cycle?.multiplier ?? 1);
          final hasLoan = member.activeLoanPrincipal > 0;
          final monthlyInterest = member.activeLoanPrincipal * (mandal.monthlyInterestRate / 100);

          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isDenis ? AppTheme.primaryGreen : Colors.grey.shade200,
                foregroundColor: isDenis ? Colors.white : AppTheme.textDark,
                child: Text(member.unitsCount.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      member.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  if (member.isAdmin)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('Admin',
                          style: TextStyle(fontSize: 10, color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    '${member.unitsCount} Names • Monthly: ₹${expectedContribution.toInt()}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (hasLoan)
                    Text(
                      'Active Loan: ₹${member.activeLoanPrincipal.toInt()} (Interest: ₹${monthlyInterest.toInt()}/mo)',
                      style: TextStyle(fontSize: 12, color: Colors.orange.shade900, fontWeight: FontWeight.w600),
                    ),
                ],
              ),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  backgroundColor: AppTheme.lightGreen,
                  foregroundColor: AppTheme.primaryGreen,
                ),
                onPressed: () async {
                  await context.push('/mandal/${mandal.id}/record-payment', extra: member.id);
                  ref.refresh(mandalDetailsProvider(mandal.id));
                  ref.refresh(mandalMembersProvider(mandal.id));
                },
                child: const Text('Collect', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ================= MEMBER PASSBOOK VIEW =================
  Widget _buildMemberView(
    BuildContext context,
    MemberDuesModel? dues,
    CycleModel? cycle,
  ) {
    if (dues == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final dateFormat = DateFormat('dd MMMM yyyy');
    final meetingDateStr = dateFormat.format(dues.nextMeetingDate);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Meeting Notice / Double submission banner
        if (dues.isDoubleMonth || (dues.meetingNotice != null && dues.meetingNotice!.isNotEmpty))
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.softGold,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.accentGold.withOpacity(0.7)),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active, color: AppTheme.accentGold, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dues.isDoubleMonth ? '2X ADVANCE COLLECTION MONTH' : 'MEETING NOTICE',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDark),
                      ),
                      Text(
                        dues.meetingNotice ?? 'Double contribution scheduled by Admin.',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textDark),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Big Primary Dues Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryGreen, Color(0xFF0D5341)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TOTAL DUE THIS MONTH',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${dues.unitsCount} Names (ભાગ)',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '₹${dues.totalDueThisMonth.toInt()}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Next Meeting: $meetingDateStr',
                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13),
              ),
              const Divider(color: Colors.white24, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Contribution Dues', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                      Text('₹${dues.contributionDue.toInt()} (${dues.unitsCount} × ₹${dues.baseAmount.toInt()})',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Loan Interest Due', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                      Text('₹${dues.totalLoanInterestDue.toInt()} (1.5% on balance)',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // My Active Loans Section
        const Text(
          'My Active Loans (મારી લોન વિગત)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
        ),
        const SizedBox(height: 8),

        if (dues.activeLoans.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.green.shade600),
                  const SizedBox(width: 12),
                  const Text('No outstanding loans. You have a clean sheet!'),
                ],
              ),
            ),
          )
        else
          ...dues.activeLoans.map((loan) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Loan Principal: ₹${loan.originalPrincipal.toInt()}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Text(
                            'Active (${loan.monthlyInterestRate}% / mo)',
                            style: TextStyle(color: Colors.orange.shade800, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Remaining Balance: ₹${loan.remainingPrincipal.toInt()}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.red.shade700,
                          ),
                        ),
                        Text(
                          'Monthly Interest: ₹${loan.currentMonthlyInterest.toInt()}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accentGold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Note: Interest is calculated strictly at 1.5% on your remaining balance only.',
                      style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 24),

        // Past Passbook Ledger
        const Text(
          'My Payment Ledger (મારી જમા રસીદ)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
        ),
        const SizedBox(height: 8),

        Card(
          child: Column(
            children: [
              _ledgerItem(
                date: '10 Nov 2026',
                title: 'Cycle #13 Contribution',
                amount: '₹5,000',
                mode: 'CASH',
                isSuccess: true,
              ),
              const Divider(height: 1),
              _ledgerItem(
                date: '10 Nov 2026',
                title: 'Loan Interest (1.5%)',
                amount: '₹300',
                mode: 'UPI',
                isSuccess: true,
              ),
              const Divider(height: 1),
              _ledgerItem(
                date: '10 Oct 2026',
                title: 'Cycle #12 Contribution',
                amount: '₹5,000',
                mode: 'CASH',
                isSuccess: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
              Icon(icon, size: 16, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ledgerItem({
    required String date,
    required String title,
    required String amount,
    required String mode,
    required bool isSuccess,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppTheme.lightGreen,
        child: const Icon(Icons.check, color: AppTheme.primaryGreen, size: 18),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text('$date • $mode', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
      trailing: Text(
        amount,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.primaryGreen),
      ),
    );
  }
}
