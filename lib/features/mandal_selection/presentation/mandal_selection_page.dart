import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/ads/ad_helper.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/language_selector_button.dart';
import '../../../core/network/network_status.dart';
import '../../notifications/data/notifications_provider.dart';
import '../../notifications/presentation/notifications_sheet.dart';
import '../../../data/models/mandal_model.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../auth/presentation/auth_controller.dart';

final mandalsListProvider = FutureProvider.autoDispose<List<MandalModel>>((ref) async {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getMyMandals();
});

class MandalSelectionPage extends ConsumerStatefulWidget {
  const MandalSelectionPage({super.key});

  @override
  ConsumerState<MandalSelectionPage> createState() => _MandalSelectionPageState();
}

class _MandalSelectionPageState extends ConsumerState<MandalSelectionPage> {
  int _selectedTabIndex = 0; // 0 = Admin, 1 = Member

  @override
  Widget build(BuildContext context) {
    final mandalsAsync = ref.watch(mandalsListProvider);
    final authState = ref.watch(authProvider);
    final lang = ref.watch(languageProvider);
    final themeMode = ref.watch(themeModeProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final isDark = themeMode == ThemeMode.dark;
    final currentUserId = authState.user?.id ?? 'user-denis';

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.tr('appName')),
        actions: [
          const LanguageSelectorButton(isLightBackground: false),
          // Notifications Bell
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
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Toggle Theme',
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggleTheme();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              context.push('/settings');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineNoticeBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.read(networkStatusProvider.notifier).startSync();
                try {
                  await ref.refresh(mandalsListProvider.future);
                  ref.read(networkStatusProvider.notifier).completeSyncSuccess();
                } catch (e) {
                  ref.read(networkStatusProvider.notifier).setSyncError(e.toString());
                }
              },
              child: mandalsAsync.when(
                data: (mandals) {
                  final adminMandals = mandals.where((m) => m.creatorUserId == currentUserId).toList();
                  final memberMandals = mandals.where((m) => m.totalUnits > 0 || m.creatorUserId != currentUserId).toList();

                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.02, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _selectedTabIndex == 0
                        ? _buildAdminTab(
                            key: const ValueKey('admin_tab_view'),
                            context: context,
                            adminMandals: adminMandals,
                            authState: authState,
                            lang: lang,
                            isDark: isDark,
                          )
                        : _buildMemberTab(
                            key: const ValueKey('member_tab_view'),
                            context: context,
                            memberMandals: memberMandals,
                            authState: authState,
                            lang: lang,
                            isDark: isDark,
                          ),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => ErrorRetryView(
                  error: err.toString(),
                  onRetry: () => ref.refresh(mandalsListProvider.future),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdBannerWidget(),
          NavigationBar(
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: (index) {
              setState(() {
                _selectedTabIndex = index;
              });
            },
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.admin_panel_settings_outlined),
                selectedIcon: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.primaryGreen),
                label: 'Admin (${lang.tr('adminTab')})',
              ),
              NavigationDestination(
                icon: const Icon(Icons.groups_outlined),
                selectedIcon: const Icon(Icons.groups_rounded, color: AppTheme.primaryGreen),
                label: 'Member (${lang.tr('memberTab')})',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 0: ADMIN VIEW
  // -------------------------------------------------------------
  Widget _buildAdminTab({
    required Key key,
    required BuildContext context,
    required List<MandalModel> adminMandals,
    required AuthState authState,
    required AppLanguage lang,
    required bool isDark,
  }) {
    final totalPool = adminMandals.fold<double>(0, (sum, m) => sum + m.totalPoolCollected);
    final totalLoans = adminMandals.fold<double>(0, (sum, m) => sum + m.totalActiveLoans);

    return ListView(
      key: key,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        // User Profile Header with Admin badge
        _userHeader(
          context: context,
          authState: authState,
          roleBadge: 'Mandal Administrator (સંચાલક)',
          roleColor: AppTheme.primaryGreen,
          icon: Icons.shield_outlined,
        ),
        const SizedBox(height: 16),

        // Prominent Create Mandal CTA Button
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
          ),
          onPressed: () async {
            await context.push('/create-mandal');
            ref.invalidate(mandalsListProvider);
          },
          icon: const Icon(Icons.add_circle, size: 22),
          label: Text(
            '+ ${lang.tr('createMandal')} (નવું મંડળ બનાવો)',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),

        // Admin Aggregated Metric Strip
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Managed Pool', style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      '₹${totalPool.toInt()}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 32, color: AppTheme.primaryGreen.withOpacity(0.2)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Loans Out', style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      '₹${totalLoans.toInt()}',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFFFBBF24) : Colors.orange.shade800),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 32, color: AppTheme.primaryGreen.withOpacity(0.2)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Active Mandals', style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted)),
                    const SizedBox(height: 2),
                    Text(
                      '${adminMandals.length}',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              lang.tr('adminMandals'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppTheme.textDark,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${adminMandals.length} Active',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (adminMandals.isEmpty)
          _emptyCard(
            icon: Icons.admin_panel_settings_outlined,
            title: 'No Mandals Managed Yet',
            description: lang.tr('noAdminMandals'),
            buttonText: lang.tr('createMandal'),
            onAction: () async {
              await context.push('/create-mandal');
              ref.invalidate(mandalsListProvider);
            },
          )
        else
          ...adminMandals.map((mandal) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/mandal/${mandal.id}?tab=admin'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppTheme.primaryGreen.withOpacity(0.12),
                            child: const Icon(Icons.admin_panel_settings, color: AppTheme.primaryGreen, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mandal.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryGreen.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Admin (સંચાલક)',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                                      ),
                                    ),
                                    Text(
                                      '₹${mandal.baseUnitAmount.toInt()} / name',
                                      style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted),
                                    ),
                                    Text(
                                      'Interest: ${mandal.monthlyInterestRate}%/mo',
                                      style: const TextStyle(fontSize: 12, color: AppTheme.accentGold, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                        ],
                      ),
                      const Divider(height: 20),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Pool: ₹${mandal.totalPoolCollected.toInt()}',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppTheme.textDark),
                          ),
                          Text(
                            'Loans: ₹${mandal.totalActiveLoans.toInt()}',
                            style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFFBBF24) : Colors.orange.shade800, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Cash: ₹${mandal.cashInHand.toInt()}',
                            style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF4ADE80) : AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: mandal.inviteCode));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Invite code "${mandal.inviteCode}" copied to clipboard!'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: isDark ? const Color(0xFF2E5948) : Colors.grey.withOpacity(0.2)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.share, size: 12, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Invite Code: ${mandal.inviteCode}',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : AppTheme.textMuted),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(Icons.copy, size: 11, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Meeting Day: ${mandal.defaultMeetingDay}th',
                            style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 1: MEMBER VIEW
  // -------------------------------------------------------------
  Widget _buildMemberTab({
    required Key key,
    required BuildContext context,
    required List<MandalModel> memberMandals,
    required AuthState authState,
    required AppLanguage lang,
    required bool isDark,
  }) {
    return ListView(
      key: key,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        // User Profile Header with Member badge
        _userHeader(
          context: context,
          authState: authState,
          roleBadge: 'Mandal Member (સભ્ય)',
          roleColor: Colors.blue.shade700,
          icon: Icons.groups_outlined,
        ),
        const SizedBox(height: 16),

        // Prominent Join Mandal CTA Button
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.accentGold,
            side: const BorderSide(color: AppTheme.accentGold, width: 1.8),
            backgroundColor: AppTheme.accentGold.withOpacity(0.06),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            await context.push('/join-mandal');
            ref.invalidate(mandalsListProvider);
          },
          icon: const Icon(Icons.group_add, size: 22, color: AppTheme.accentGold),
          label: Text(
            '+ ${lang.tr('joinMandal')} (કોડથી જોડાઓ)',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.accentGold),
          ),
        ),
        const SizedBox(height: 16),

        // Member Savings Tip Strip
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF332608) : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? const Color(0xFFB45309) : AppTheme.accentGold.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppTheme.accentGold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Rule: Members can hold multiple names (e.g. 5 names = ₹5,000/mo). Loan interest is strictly 1.5% on remaining principal.',
                  style: TextStyle(fontSize: 11.5, color: isDark ? const Color(0xFFFDE68A) : AppTheme.textDark, height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              lang.tr('memberMandals'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppTheme.textDark,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${memberMandals.length} Joined',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue.shade700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (memberMandals.isEmpty)
          _emptyCard(
            icon: Icons.groups_outlined,
            title: 'No Mandals Joined Yet',
            description: lang.tr('noMemberMandals'),
            buttonText: lang.tr('joinMandal'),
            onAction: () async {
              await context.push('/join-mandal');
              ref.invalidate(mandalsListProvider);
            },
          )
        else
          ...memberMandals.map((mandal) {
            final isCreator = mandal.creatorUserId == (authState.user?.id ?? 'user-denis');
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/mandal/${mandal.id}?tab=member'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.blue.shade50,
                            child: Icon(Icons.savings_outlined, color: Colors.blue.shade700, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mandal.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isCreator
                                            ? AppTheme.primaryGreen.withOpacity(0.12)
                                            : (isDark ? Colors.blue.shade900.withOpacity(0.3) : Colors.blue.shade50),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isCreator ? 'Admin & Member' : 'Member (સભ્ય)',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isCreator ? AppTheme.primaryGreen : (isDark ? const Color(0xFF60A5FA) : Colors.blue.shade700),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Base: ₹${mandal.baseUnitAmount.toInt()}/name',
                                      style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted),
                                    ),
                                    Text(
                                      'Interest: ${mandal.monthlyInterestRate}%',
                                      style: const TextStyle(fontSize: 12, color: AppTheme.accentGold, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                        ],
                      ),
                      const Divider(height: 20),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Due Date: ${mandal.defaultMeetingDay}th of month',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white : AppTheme.textDark),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.green.shade900.withOpacity(0.35) : Colors.green.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Standard 1x Single',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFF4ADE80) : Colors.green.shade800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Tap to view My Dues & Passbook ->',
                            style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF4ADE80) : AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Code: ${mandal.inviteCode}',
                            style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  // -------------------------------------------------------------
  // HELPER WIDGETS
  // -------------------------------------------------------------
  Widget _userHeader({
    required BuildContext context,
    required AuthState authState,
    required String roleBadge,
    required Color roleColor,
    required IconData icon,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push('/settings'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primaryGreen, AppTheme.darkGreen],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: Colors.white.withOpacity(0.2),
              child: const Icon(Icons.person, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        authState.user?.name ?? 'Member',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    authState.user?.phoneNumber ?? '',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 12, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          roleBadge,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String description,
    required String buttonText,
    required VoidCallback onAction,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: isDark ? const Color(0xFF2B4D40) : Colors.grey.withOpacity(0.12),
              child: Icon(icon, size: 32, color: isDark ? const Color(0xFFD1D5DB) : Colors.grey),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF9CA3AF) : AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onAction,
              child: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }
}
