import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/ads/ad_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/member_model.dart';
import '../../../data/models/mandal_model.dart';
import '../../../data/models/cycle_model.dart';
import '../../../data/models/loan_model.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../dashboard/presentation/mandal_home_page.dart';
import '../../notifications/data/notifications_provider.dart';
import 'repay_loan_page.dart';

class RecordPaymentPage extends ConsumerStatefulWidget {
  const RecordPaymentPage({
    super.key,
    required this.mandalId,
    this.preselectedMemberId,
  });

  final String mandalId;
  final String? preselectedMemberId;

  @override
  ConsumerState<RecordPaymentPage> createState() => _RecordPaymentPageState();
}

class _RecordPaymentPageState extends ConsumerState<RecordPaymentPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedMemberId;
  final _contributionController = TextEditingController();
  final _interestController = TextEditingController();
  final _principalRepayController = TextEditingController(text: '0');
  final _remarksController = TextEditingController();
  final String _paymentMode = 'CASH';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedMemberId = widget.preselectedMemberId;
  }

  @override
  void dispose() {
    _contributionController.dispose();
    _interestController.dispose();
    _principalRepayController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _onMemberSelected(MemberModel member, MandalModel mandal, CycleModel cycle, List<LoanModel> allLoans) {
    setState(() {
      _selectedMemberId = member.id;
      final expectedContribution = member.unitsCount * mandal.baseUnitAmount * cycle.multiplier;
      _contributionController.text = expectedContribution.toInt().toString();

      final memberLoans = allLoans.where((l) => l.memberId == member.id && l.status == 'ACTIVE').toList();
      // Exclude loans disbursed in the current cycle that had upfront interest deducted
      final chargeableLoans = memberLoans.where((l) => !(l.deductUpfrontInterest && l.disbursedCycleNumber == cycle.cycleNumber)).toList();

      if (chargeableLoans.isNotEmpty) {
        final monthlyInterest = chargeableLoans.fold<double>(0.0, (s, l) => s + l.currentMonthlyInterest);
        _interestController.text = monthlyInterest.toInt().toString();
      } else if (member.activeLoanPrincipal > 0 && memberLoans.isEmpty) {
        // Legacy ongoing balance
        final monthlyInterest = member.activeLoanPrincipal * (mandal.monthlyInterestRate / 100);
        _interestController.text = monthlyInterest.toInt().toString();
      } else {
        _interestController.text = '0';
      }
    });
  }

  Future<void> _handleSubmit(CycleModel cycle) async {
    if (!_formKey.currentState!.validate() || _selectedMemberId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a member')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);
      await repo.recordPayment(
        mandalId: widget.mandalId,
        cycleId: cycle.id,
        memberId: _selectedMemberId!,
        contributionAmount: double.parse(_contributionController.text.trim()),
        loanInterestAmount: double.parse(_interestController.text.trim()),
        loanPrincipalRepaid: double.parse(_principalRepayController.text.trim()),
        paymentMode: _paymentMode,
        remarks: _remarksController.text.trim().isEmpty ? null : _remarksController.text.trim(),
      );

      ref.read(notificationsProvider.notifier).addNotification(
        mandalId: widget.mandalId,
        title: '✅ Monthly Payment Received',
        message: '₹${_contributionController.text.trim()} contribution recorded via $_paymentMode.',
        type: 'PAYMENT_COLLECTED',
      );

      // Invalidate providers to ensure MandalHome and Passbook reflect updated payment data immediately
      ref.invalidate(mandalDetailsProvider(widget.mandalId));
      ref.invalidate(mandalMembersProvider(widget.mandalId));
      ref.invalidate(currentCycleProvider(widget.mandalId));
      ref.invalidate(myDuesProvider(widget.mandalId));
      ref.invalidate(activeLoansProvider(widget.mandalId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Payment recorded successfully!'),
          ),
        );
        context.pop();
        AdHelper.showInterstitialAd();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error recording payment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mandalAsync = ref.watch(mandalDetailsProvider(widget.mandalId));
    final membersAsync = ref.watch(mandalMembersProvider(widget.mandalId));
    final cycleAsync = ref.watch(currentCycleProvider(widget.mandalId));
    final loansAsync = ref.watch(activeLoansProvider(widget.mandalId));

    if (mandalAsync.isLoading || membersAsync.isLoading || cycleAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final mandal = mandalAsync.value!;
    final members = membersAsync.value ?? [];
    final cycle = cycleAsync.value!;
    final allLoans = loansAsync.value ?? [];

    // Auto select first or preselected member
    if (_selectedMemberId == null && members.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onMemberSelected(members.first, mandal, cycle, allLoans);
      });
    }

    final selectedMember = members.firstWhere(
      (m) => m.id == _selectedMemberId,
      orElse: () => members.isNotEmpty ? members.first : const MemberModel(
        id: '',
        mandalId: '',
        userId: '',
        name: '',
        phoneNumber: '',
        unitsCount: 1,
        role: 'MEMBER',
      ),
    );

    final memberLoans = allLoans.where((l) => l.memberId == selectedMember.id && l.status == 'ACTIVE').toList();
    final upfrontLoansThisCycle = memberLoans.where((l) => l.deductUpfrontInterest && l.disbursedCycleNumber == cycle.cycleNumber).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Collection (જમા નોંધણી)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Member Selection
              const Text(
                'Select Member',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedMemberId,
                items: members.map((m) {
                  return DropdownMenuItem<String>(
                    value: m.id,
                    child: Text('${m.name} (${m.unitsCount} names)'),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id != null) {
                    final m = members.firstWhere((x) => x.id == id);
                    _onMemberSelected(m, mandal, cycle, allLoans);
                  }
                },
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),

              // Member status banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${selectedMember.unitsCount} Names • Base: ₹${mandal.baseUnitAmount.toInt()}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    if (selectedMember.activeLoanPrincipal > 0)
                      Text(
                        'Active Loan: ₹${selectedMember.activeLoanPrincipal.toInt()}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.orange.shade900),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (upfrontLoansThisCycle.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'આ મહિનાનું કપાત વ્યાજ (₹${upfrontLoansThisCycle.fold<double>(0.0, (s, l) => s + l.upfrontInterestDeducted).toInt()}) લોન આપતી વખતે જ જમા થઈ ગયેલ છે. આ મીટીંગમાં વ્યાજ ભરવાનું રહેશે નહીં.',
                          style: TextStyle(fontSize: 12, color: Colors.blue.shade900, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Monthly Contribution
              TextFormField(
                controller: _contributionController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Monthly Contribution (માસિક હપ્તો)',
                  prefixText: '₹ ',
                  prefixIcon: const Icon(Icons.currency_rupee),
                  helperText: '${selectedMember.unitsCount} units × ₹${mandal.baseUnitAmount.toInt()} × ${cycle.multiplier}x multiplier',
                ),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  if (n == null || n < 0) return 'Invalid amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Loan Interest (1.5% calculation on remaining principal)
              TextFormField(
                controller: _interestController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Loan Interest (વ્યાજની રકમ - ${mandal.monthlyInterestRate}%)',
                  prefixText: '₹ ',
                  prefixIcon: const Icon(Icons.percent),
                  helperText: selectedMember.activeLoanPrincipal > 0
                      ? '${mandal.monthlyInterestRate}% on remaining ₹${selectedMember.activeLoanPrincipal.toInt()}'
                      : 'No active loans for this member',
                ),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  if (n == null || n < 0) return 'Invalid amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Optional: Principal Repayment
              if (selectedMember.activeLoanPrincipal > 0) ...[
                TextFormField(
                  controller: _principalRepayController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Principal Repayment (મુદ્દલ પરત - વૈકલ્પિક)',
                    prefixText: '₹ ',
                    prefixIcon: const Icon(Icons.savings_outlined),
                    helperText: 'Max principal: ₹${selectedMember.activeLoanPrincipal.toInt()}',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    if (n == null || n < 0) return 'Invalid amount';
                    if (n > selectedMember.activeLoanPrincipal) {
                      return 'Cannot exceed remaining principal';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Payment Mode Display (Strictly Cash)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.payments_outlined, color: AppTheme.primaryGreen, size: 24),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Payment Mode: CASH ONLY (રોકડ રકમ)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryGreen),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Mandal offline collection: all members contribute in physical cash.',
                            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Remarks
              TextFormField(
                controller: _remarksController,
                decoration: const InputDecoration(
                  labelText: 'Remarks / Notes (નોંધ)',
                  hintText: 'e.g. Paid in cash at monthly meeting',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : () => _handleSubmit(cycle),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Record Payment (જમા કરો)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
