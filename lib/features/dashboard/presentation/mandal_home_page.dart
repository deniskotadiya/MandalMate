import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/ads/ad_helper.dart';
import '../../../core/network/network_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/language_selector_button.dart';
import '../../../data/models/mandal_model.dart';
import '../../../data/models/member_model.dart';
import '../../../data/models/cycle_model.dart';
import '../../../data/models/dues_model.dart';
import '../../../data/models/join_request_model.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../notifications/data/notifications_provider.dart';
import '../../notifications/presentation/notifications_sheet.dart';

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

final mandalJoinRequestsProvider =
    FutureProvider.family.autoDispose<List<JoinRequestModel>, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getJoinRequests(id);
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
  const MandalHomePage({
    super.key,
    required this.mandalId,
    this.initialTabIndex = 0,
  });
  final String mandalId;
  final int initialTabIndex;

  @override
  ConsumerState<MandalHomePage> createState() => _MandalHomePageState();
}

class _MandalHomePageState extends ConsumerState<MandalHomePage> with SingleTickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    ref.read(networkStatusProvider.notifier).startSync();
    try {
      await Future.wait([
        ref.refresh(mandalDetailsProvider(widget.mandalId).future),
        ref.refresh(mandalMembersProvider(widget.mandalId).future),
        ref.refresh(currentCycleProvider(widget.mandalId).future),
        ref.refresh(myDuesProvider(widget.mandalId).future),
      ]);
      ref.read(networkStatusProvider.notifier).completeSyncSuccess();
    } catch (e) {
      ref.read(networkStatusProvider.notifier).setSyncError(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final mandalAsync = ref.watch(mandalDetailsProvider(widget.mandalId));
    final membersAsync = ref.watch(mandalMembersProvider(widget.mandalId));
    final cycleAsync = ref.watch(currentCycleProvider(widget.mandalId));
    final duesAsync = ref.watch(myDuesProvider(widget.mandalId));
    final authState = ref.watch(authProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return mandalAsync.when(
      data: (mandal) {
        final currentUserId = authState.user?.id ?? '';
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
              const LanguageSelectorButton(isLightBackground: false),
              // Notifications Bell with Badge
              IconButton(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_outlined, size: 22),
                    if (unreadCount > 0)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppTheme.alertRed,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                          child: Text(
                            '$unreadCount',
                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                tooltip: 'Notifications',
                onPressed: () => NotificationsSheet.show(context),
              ),
              IconButton(
                icon: const Icon(Icons.settings),
                tooltip: 'Settings',
                onPressed: () => context.push('/settings'),
              ),
              // Share Invite Link & Code
              IconButton(
                icon: const Icon(Icons.share, size: 20),
                tooltip: 'Share Mandal Invite Link',
                onPressed: () async {
                  final text = 'Join our Bachat Mandal "${mandal.name}" on MandalMate!\n\n'
                      'Click to view details & join directly:\n'
                      'https://mandalmate.com/join?code=${mandal.inviteCode}\n\n'
                      'Or enter invite code in the app: ${mandal.inviteCode}';
                  try {
                    await Share.share(text, subject: 'Join ${mandal.name} on MandalMate');
                  } catch (_) {
                    Clipboard.setData(ClipboardData(text: mandal.inviteCode));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Invite code "${mandal.inviteCode}" copied to clipboard!'),
                        ),
                      );
                    }
                  }
                },
              ),
              const SizedBox(width: 4),
            ],
            bottom: (isAdmin && isMember)
                ? TabBar(
                    controller: _tabController,
                    indicatorColor: AppTheme.accentGold,
                    indicatorWeight: 3.5,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    tabs: [
                      const Tab(
                        icon: Icon(Icons.admin_panel_settings_outlined, size: 18),
                        text: 'Admin Overview (વહીવટ)',
                      ),
                      Tab(
                        icon: const Icon(Icons.menu_book, size: 18),
                        text: 'My Passbook (${currentUserMember.unitsCount} Names)',
                      ),
                    ],
                  )
                : null,
          ),
          body: Column(
            children: [
              // Global Offline / Sync Failure Warning Banner
              const OfflineNoticeBanner(),

              // Main Content (Smooth TabBarView for Dual-Role Users)
              Expanded(
                child: (isAdmin && !isMember)
                    ? RefreshIndicator(
                        onRefresh: _refreshAll,
                        child: _buildAdminView(context, mandal, members, cycleAsync.value, isDark),
                      )
                    : (!isAdmin && isMember)
                        ? RefreshIndicator(
                            onRefresh: _refreshAll,
                            child: _buildMemberView(context, mandal, duesAsync.value, cycleAsync.value, isDark),
                          )
                        : TabBarView(
                            controller: _tabController,
                            physics: const BouncingScrollPhysics(),
                            children: [
                              RefreshIndicator(
                                onRefresh: _refreshAll,
                                child: _buildAdminView(context, mandal, members, cycleAsync.value, isDark),
                              ),
                              RefreshIndicator(
                                onRefresh: _refreshAll,
                                child: _buildMemberView(context, mandal, duesAsync.value, cycleAsync.value, isDark),
                              ),
                            ],
                          ),
              ),
            ],
          ),
          bottomNavigationBar: const SafeArea(
            child: AdBannerWidget(),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Mandal')),
        body: ErrorRetryView(
          error: err.toString(),
          onRetry: _refreshAll,
        ),
      ),
    );
  }

  // ================= ADMIN VIEW =================
  Widget _buildAdminView(
    BuildContext context,
    MandalModel mandal,
    List<MemberModel> members,
    CycleModel? cycle,
    bool isDark,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final meetingDateStr = cycle != null ? dateFormat.format(cycle.meetingDate) : 'Pending';

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
        // Meeting Notice & Alert Banner
        if (cycle != null && (cycle.isDoubleMonth || (cycle.notes != null && cycle.notes!.isNotEmpty)))
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF332608) : AppTheme.softGold,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isDark ? const Color(0xFFB45309) : AppTheme.accentGold.withOpacity(0.6)),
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
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? const Color(0xFFFDE68A) : AppTheme.textDark),
                      ),
                      Text(
                        cycle.notes ?? 'Double advance collection for festival month.',
                        style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFFDE68A) : AppTheme.textDark),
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
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                title: 'Active Loans Out',
                value: '₹${mandal.totalActiveLoans.toInt()}',
                color: Colors.orange.shade800,
                icon: Icons.request_quote,
                isDark: isDark,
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
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                title: 'Interest Earned',
                value: '₹${mandal.totalInterestEarned.toInt()}',
                color: AppTheme.accentGold,
                icon: Icons.trending_up,
                isDark: isDark,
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
        const SizedBox(height: 16),

        // Pending Join Requests for Admin
        ref.watch(mandalJoinRequestsProvider(mandal.id)).when(
          data: (requests) {
            final pending = requests.where((r) => r.isPending).toList();
            if (pending.isEmpty) return const SizedBox.shrink();

            return Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.amber.shade400, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person_add, color: Colors.orange, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Pending Join Requests (${pending.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...pending.map((req) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(req.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.lightGreen,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${req.unitsCount} Units (₹${(req.unitsCount * mandal.baseUnitAmount).toInt()})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.primaryGreen),
                              ),
                            ),
                          ],
                        ),
                        if (req.userEmail.isNotEmpty)
                          Text(req.userEmail, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red.shade700,
                                side: BorderSide(color: Colors.red.shade300),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              ),
                              onPressed: () async {
                                final repo = ref.read(mandalRepositoryProvider);
                                await repo.respondJoinRequest(
                                  mandalId: mandal.id,
                                  requestId: req.id,
                                  action: 'REJECT',
                                );
                                ref.refresh(mandalJoinRequestsProvider(mandal.id));
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Rejected request from ${req.userName}')),
                                  );
                                }
                              },
                              child: const Text('Reject (નામંજૂર)'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryGreen,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              ),
                              onPressed: () async {
                                final repo = ref.read(mandalRepositoryProvider);
                                await repo.respondJoinRequest(
                                  mandalId: mandal.id,
                                  requestId: req.id,
                                  action: 'ACCEPT',
                                );
                                ref.refresh(mandalJoinRequestsProvider(mandal.id));
                                ref.refresh(mandalMembersProvider(mandal.id));
                                ref.refresh(mandalDetailsProvider(mandal.id));
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppTheme.primaryGreen,
                                      content: Text('${req.userName} is now an active member!'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Accept (મંજૂર કરો)'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),

        // Quick Actions Grid
        Text(
          'Admin Actions (સંચાલન વિકલ્પો)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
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
            Expanded(
              child: Text(
                'Members (${members.length}) • ${mandal.totalUnits} Total Units',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryGreen,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.person_add_alt_1, size: 16),
              label: const Text(
                '+ Add Existing (જૂના સભ્ય)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _showAddExistingMemberSheet(context, mandal),
            ),
            const SizedBox(width: 8),
            Text(
              'Rate: ${mandal.monthlyInterestRate}% / mo',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),

        ...members.map((member) {
          final currentUser = ref.watch(authProvider).user;
          final isMe = currentUser != null &&
              (member.userId == currentUser.id ||
                  member.phoneNumber.replaceAll(' ', '') ==
                      currentUser.phoneNumber.replaceAll(' ', ''));
          final expectedContribution = member.unitsCount * mandal.baseUnitAmount * (cycle?.multiplier ?? 1);
          final hasLoan = member.activeLoanPrincipal > 0;
          final monthlyInterest = member.activeLoanPrincipal * (mandal.monthlyInterestRate / 100);

          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isMe ? AppTheme.primaryGreen : Colors.grey.shade200,
                foregroundColor: isMe ? Colors.white : AppTheme.textDark,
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
    ),
  );
}

  // ================= MEMBER PASSBOOK VIEW =================
  Widget _buildMemberView(
    BuildContext context,
    MandalModel mandal,
    MemberDuesModel? dues,
    CycleModel? cycle,
    bool isDark,
  ) {
    if (dues == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final dateFormat = DateFormat('dd MMMM yyyy');
    final meetingDateStr = dateFormat.format(dues.nextMeetingDate);

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
        // Meeting Notice / Double submission banner
        if (dues.isDoubleMonth || (dues.meetingNotice != null && dues.meetingNotice!.isNotEmpty))
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF332608) : AppTheme.softGold,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? const Color(0xFFB45309) : AppTheme.accentGold.withOpacity(0.7)),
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
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? const Color(0xFFFDE68A) : AppTheme.textDark),
                      ),
                      Text(
                        dues.meetingNotice ?? 'Double contribution scheduled by Admin.',
                        style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFFDE68A) : AppTheme.textDark),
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
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Contribution Dues', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                        Text('₹${dues.contributionDue.toInt()} (${dues.unitsCount} × ₹${dues.baseAmount.toInt()})',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Loan Interest Due', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
                        Text('₹${dues.totalLoanInterestDue.toInt()} (1.5% on balance)',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ================= DEDICATED MEMBER UPDATES & RULES SECTION =================
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? const Color(0xFF26473B) : const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.feed_outlined, color: isDark ? AppTheme.accentGold : AppTheme.primaryGreen, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Mandal Live Rules & Status',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isDark ? Colors.white : AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('Live Sync', style: TextStyle(fontSize: 10, color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: isDark ? const Color(0xFF26473B) : const Color(0xFFE5E7EB)),
              const SizedBox(height: 12),

              _ruleRow(
                icon: Icons.calendar_today,
                title: 'Current Collection Date',
                value: meetingDateStr,
                badge: cycle?.notes != null ? 'Changed by Admin' : 'Default ${mandal.defaultMeetingDay}th',
                badgeColor: cycle?.notes != null ? Colors.orange.shade800 : AppTheme.primaryGreen,
              ),
              const SizedBox(height: 10),

              _ruleRow(
                icon: Icons.payments_outlined,
                title: 'Amount Submission Mode',
                value: dues.isDoubleMonth
                    ? '2X DOUBLE ADVANCE (₹${(mandal.baseUnitAmount * 2).toInt()}/name)'
                    : 'Standard Single (1X • ₹${mandal.baseUnitAmount.toInt()}/name)',
                badge: dues.isDoubleMonth ? '2x Double Active' : 'Normal 1x',
                badgeColor: dues.isDoubleMonth ? Colors.deepOrange : Colors.blue.shade700,
              ),
              const SizedBox(height: 10),

              _ruleRow(
                icon: Icons.percent,
                title: 'Active Loan Interest Rate',
                value: '${mandal.monthlyInterestRate}% / month',
                badge: 'Only on Remaining Principal',
                badgeColor: AppTheme.accentGold,
              ),

              if (cycle?.notes != null && cycle!.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF332608) : AppTheme.softGold,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isDark ? const Color(0xFFB45309) : AppTheme.accentGold.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.campaign, color: AppTheme.accentGold, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Admin Announcement: ${cycle.notes}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? const Color(0xFFFDE68A) : AppTheme.textDark),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),

        // My Active Loans Section
        Text(
          'My Active Loans (મારી લોન વિગત)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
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
                  const Expanded(
                    child: Text('No outstanding loans. You have a clean sheet!'),
                  ),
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
                      children: [
                        Expanded(
                          child: Text(
                            'Loan Principal: ₹${loan.originalPrincipal.toInt()}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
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
                    if (loan.deductUpfrontInterest && loan.upfrontInterestDeducted > 0) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.lightGreen,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'In-Hand Received (રોકડા મળેલ):',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primaryGreen),
                            ),
                            Text(
                              '₹${loan.inHandAmount.toInt()} (₹${loan.upfrontInterestDeducted.toInt()} કપાત)',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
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
        Text(
          'My Payment Ledger (મારી જમા રસીદ)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
        ),
        const SizedBox(height: 8),

        if (dues.paymentHistory.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_outlined, color: Colors.grey.shade400, size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'No payment history yet (કોઈ જમા રસીદ નથી). Receipts will appear here once dues are recorded.',
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (int i = 0; i < dues.paymentHistory.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _ledgerItem(
                    date: DateFormat('dd MMM yyyy').format(dues.paymentHistory[i].recordedAt),
                    title: 'Payment Received (${dues.paymentHistory[i].unitsCount} Unit${dues.paymentHistory[i].unitsCount == 1 ? '' : 's'})',
                    amount: '₹${dues.paymentHistory[i].totalPaid.toInt()}',
                    mode: dues.paymentHistory[i].paymentMode,
                    isSuccess: true,
                  ),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}

  Widget _ruleRow({
    required IconData icon,
    required String title,
    required String value,
    required String badge,
    required Color badgeColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted),
                const SizedBox(width: 6),
                Text(title, style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted)),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor.withOpacity(isDark ? 0.25 : 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badge,
                style: TextStyle(fontSize: 10, color: badgeColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : AppTheme.textDark)),
      ],
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? const Color(0xFF26473B) : const Color(0xFFE5E7EB)),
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
              Text(title, style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted)),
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

  void _showAddExistingMemberSheet(BuildContext context, MandalModel mandal) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final unitsCtrl = TextEditingController(text: '1');
    final loanCtrl = TextEditingController(text: '0');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomPadding = MediaQuery.of(ctx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: bottomPadding + 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Add Existing Member (જૂના સભ્ય)',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const Text(
                        'Directly register a member from an ongoing mandal with their units & existing loan balance.',
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Member Full Name *',
                          prefixIcon: Icon(Icons.person),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter member name' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number *',
                          prefixIcon: Icon(Icons.phone),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter phone number';
                          final clean = v.replaceAll(RegExp(r'\D'), '');
                          if (clean.length < 10) return 'Enter 10-digit phone number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: unitsCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Units / Names *',
                                prefixIcon: Icon(Icons.format_list_numbered),
                              ),
                              validator: (v) {
                                final n = int.tryParse(v ?? '');
                                if (n == null || n < 1) return 'Min 1 unit';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: loanCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Active Loan (₹)',
                                prefixIcon: Icon(Icons.currency_rupee),
                              ),
                              validator: (v) {
                                if (v != null && v.trim().isNotEmpty) {
                                  final num = double.tryParse(v.trim());
                                  if (num == null || num < 0) return 'Invalid amount';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setSheetState(() => isSaving = true);
                                try {
                                  final repo = ref.read(mandalRepositoryProvider);
                                  await repo.addExistingMember(
                                    mandalId: mandal.id,
                                    name: nameCtrl.text.trim(),
                                    phoneNumber: phoneCtrl.text.trim(),
                                    unitsCount: int.parse(unitsCtrl.text.trim()),
                                    activeLoanPrincipal: double.tryParse(loanCtrl.text.trim()) ?? 0.0,
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  ref.refresh(mandalMembersProvider(mandal.id));
                                  ref.refresh(mandalDetailsProvider(mandal.id));
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppTheme.primaryGreen,
                                        content: Text('Member "${nameCtrl.text.trim()}" added successfully!'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setSheetState(() => isSaving = false);
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppTheme.alertRed,
                                        content: Text(e.toString().replaceAll('Exception: ', '')),
                                      ),
                                    );
                                  }
                                }
                              },
                        child: isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Add Member (સભ્ય ઉમેરો)'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _ledgerItem({
    required String date,
    required String title,
    required String amount,
    required String mode,
    required bool isSuccess,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isDark ? const Color(0xFF13251E) : AppTheme.lightGreen,
        child: const Icon(Icons.check, color: AppTheme.primaryGreen, size: 18),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDark ? Colors.white : AppTheme.textDark)),
      subtitle: Text('$date • $mode', style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted)),
      trailing: Text(
        amount,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.primaryGreen),
      ),
    );
  }
}
