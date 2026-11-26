import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/mandal_model.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../auth/presentation/auth_controller.dart';

final mandalsListProvider = FutureProvider.autoDispose<List<MandalModel>>((ref) async {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getMyMandals();
});

class MandalSelectionPage extends ConsumerWidget {
  const MandalSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mandalsAsync = ref.watch(mandalsListProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Mandals (મારા મંડળો)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
              context.go('/auth/login');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(mandalsListProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // User Header
            Container(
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
                        Text(
                          authState.user?.name ?? 'Denis Patel',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          authState.user?.phoneNumber ?? '+91 98765 43210',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons: Create Mandal & Join Mandal
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryGreen,
                      side: const BorderSide(color: AppTheme.primaryGreen, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () async {
                      await context.push('/create-mandal');
                      ref.refresh(mandalsListProvider.future);
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    label: const Text('Create Mandal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.accentGold,
                      side: const BorderSide(color: AppTheme.accentGold, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () async {
                      await context.push('/join-mandal');
                      ref.refresh(mandalsListProvider.future);
                    },
                    icon: const Icon(Icons.group_add_outlined, size: 20),
                    label: const Text('Join by Code'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            const Text(
              'Your Active Mandals',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
            ),
            const SizedBox(height: 8),

            mandalsAsync.when(
              data: (mandals) {
                if (mandals.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No mandals found. Create or join one above!'),
                    ),
                  );
                }
                return Column(
                  children: mandals.map((mandal) {
                    final isAdmin = mandal.creatorUserId == (authState.user?.id ?? 'user-denis');
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.push('/mandal/${mandal.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppTheme.primaryGreen.withOpacity(0.12),
                                    child: const Icon(Icons.account_balance_wallet,
                                        color: AppTheme.primaryGreen),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          mandal.name,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isAdmin
                                                    ? AppTheme.primaryGreen.withOpacity(0.1)
                                                    : Colors.blue.shade50,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                isAdmin ? 'Admin' : 'Member',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: isAdmin
                                                      ? AppTheme.primaryGreen
                                                      : Colors.blue.shade700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Base: ₹${mandal.baseUnitAmount.toInt()}/name',
                                              style: const TextStyle(
                                                  fontSize: 12, color: AppTheme.textMuted),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Interest: ${mandal.monthlyInterestRate}%',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.accentGold,
                                                  fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                                ],
                              ),
                              const Divider(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Pool: ₹${mandal.totalPoolCollected.toInt()}',
                                    style: const TextStyle(
                                        fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Active Loans: ₹${mandal.totalActiveLoans.toInt()}',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.orange.shade800,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Code: ${mandal.inviteCode}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ],
        ),
      ),
    );
  }
}
