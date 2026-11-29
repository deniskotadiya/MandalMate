import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../notifications/data/notifications_provider.dart';
import '../../dashboard/presentation/mandal_home_page.dart';
import 'repay_loan_page.dart';

class DisburseLoanPage extends ConsumerStatefulWidget {
  const DisburseLoanPage({super.key, required this.mandalId});
  final String mandalId;

  @override
  ConsumerState<DisburseLoanPage> createState() => _DisburseLoanPageState();
}

class _DisburseLoanPageState extends ConsumerState<DisburseLoanPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedMemberId;
  final _amountController = TextEditingController(text: '30000');
  final _interestRateController = TextEditingController(text: '1.5');
  DateTime _disbursedDate = DateTime.now();
  bool _deductUpfrontInterest = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _interestRateController.dispose();
    super.dispose();
  }

  Future<void> _handleDisburse() async {
    if (!_formKey.currentState!.validate() || _selectedMemberId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a member')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);
      final loanAmount = double.parse(_amountController.text.trim());
      final rate = double.parse(_interestRateController.text.trim());
      final upfrontInterest = _deductUpfrontInterest ? (loanAmount * (rate / 100.0)).roundToDouble() : 0.0;
      final inHandCash = loanAmount - upfrontInterest;

      await repo.disburseLoan(
        mandalId: widget.mandalId,
        memberId: _selectedMemberId!,
        amount: loanAmount,
        monthlyInterestRate: rate,
        disbursedDate: _disbursedDate,
        deductUpfrontInterest: _deductUpfrontInterest,
        upfrontInterestDeducted: upfrontInterest,
        netDisbursedAmount: inHandCash,
      );

      final msg = _deductUpfrontInterest
          ? '💰 Loan of ₹${loanAmount.toInt()} disbursed (₹${upfrontInterest.toInt()} 1st mo. interest deducted. ₹${inHandCash.toInt()} cash given in hand).'
          : '💰 Loan of ₹${loanAmount.toInt()} disbursed at $rate% monthly interest.';

      ref.read(notificationsProvider.notifier).addNotification(
        mandalId: widget.mandalId,
        title: '💰 New Loan Disbursed',
        message: msg,
        type: 'LOAN_DISBURSED',
      );

      // Invalidate providers to ensure MandalHome and Passbook reflect updated loan data immediately
      ref.invalidate(mandalDetailsProvider(widget.mandalId));
      ref.invalidate(mandalMembersProvider(widget.mandalId));
      ref.invalidate(currentCycleProvider(widget.mandalId));
      ref.invalidate(myDuesProvider(widget.mandalId));
      ref.invalidate(activeLoansProvider(widget.mandalId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Loan disbursed and recorded successfully!'),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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

    if (mandalAsync.isLoading || membersAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final mandal = mandalAsync.value!;
    final members = membersAsync.value ?? [];

    if (_selectedMemberId == null && members.isNotEmpty) {
      _selectedMemberId = members.first.id;
    }

    final loanAmount = double.tryParse(_amountController.text) ?? 0.0;
    final interestRate = double.tryParse(_interestRateController.text) ?? mandal.monthlyInterestRate;
    final monthlyInterest = loanAmount * (interestRate / 100.0);
    final upfrontInterest = _deductUpfrontInterest ? monthlyInterest : 0.0;
    final inHandCash = loanAmount - upfrontInterest;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disburse Loan (ધિરાણ આપો)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Available Cash Info
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Available Cash in Pool:', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '₹${mandal.cashInHand.toInt()}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryGreen),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Select Member
              const Text('Borrowing Member (લેનાર સભ્ય)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedMemberId,
                items: members.map((m) {
                  return DropdownMenuItem<String>(
                    value: m.id,
                    child: Text('${m.name} (${m.unitsCount} names)'),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedMemberId = val),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.person)),
              ),
              const SizedBox(height: 16),

              // Loan Amount
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Loan Principal Amount (લોનની રકમ)',
                  prefixText: '₹ ',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                validator: (v) {
                  final num = double.tryParse(v ?? '');
                  if (num == null || num <= 0) return 'Enter valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Interest Rate
              TextFormField(
                controller: _interestRateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Monthly Interest Rate (%)',
                  suffixText: '% per month',
                  prefixIcon: Icon(Icons.percent),
                ),
                validator: (v) {
                  final num = double.tryParse(v ?? '');
                  if (num == null || num < 0) return 'Enter valid rate';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Disbursed Date
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: const Text('Disbursement Date', style: TextStyle(fontSize: 14)),
                subtitle: Text(
                  DateFormat('dd MMMM yyyy').format(_disbursedDate),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _disbursedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) setState(() => _disbursedDate = picked);
                  },
                  child: const Text('Change'),
                ),
              ),
              const SizedBox(height: 16),

              // Upfront Interest Switch Tile
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: SwitchListTile(
                  secondary: const Icon(Icons.content_cut, color: AppTheme.primaryGreen),
                  title: const Text(
                    'Deduct 1st Month Interest Upfront (કપાત વ્યાજ)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Member receives net cash after deducting 1st month interest. Full loan principal is assigned to borrower.',
                    style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                  ),
                  value: _deductUpfrontInterest,
                  onChanged: (val) => setState(() => _deductUpfrontInterest = val),
                ),
              ),
              const SizedBox(height: 16),

              // Dynamic Calculation Breakdown Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.softGold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentGold.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.calculate_outlined, color: AppTheme.accentGold, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Disbursement Calculation (નાણાકીય હિસાબ):',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDark),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text('Loan Principal Assigned (લોનની રકમ):', style: TextStyle(fontSize: 13)),
                        ),
                        Text(
                          '₹${loanAmount.toInt()}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (_deductUpfrontInterest) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text('1st Mo. Upfront Interest ($interestRate% કપાત):', style: const TextStyle(fontSize: 13, color: AppTheme.alertRed)),
                          ),
                          Text(
                            '- ₹${upfrontInterest.toInt()}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.alertRed),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text('Monthly Interest Rate:', style: TextStyle(fontSize: 13)),
                        ),
                        Text(
                          '$interestRate% per month',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Cash Handed to Member (રોકડા આપવાની રકમ):',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                          ),
                        ),
                        Text(
                          '₹${inHandCash.toInt()}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _deductUpfrontInterest
                            ? '💡 હિસાબ: સભ્યને હાથમાં ₹${inHandCash.toInt()} રોકડા અપાશે. સભ્યના ખાતે પૂરા ₹${loanAmount.toInt()} લોન તરીકે લખાશે. પ્રથમ મહિનાનું વ્યાજ (₹${upfrontInterest.toInt()}) કપાત થઈ ગયેલ હોવાથી, આજના મંડળમાં સભ્યએ આ લોનનું વ્યાજ ભરવાનું રહેશે નહીં. આવતા મહિનાથી બાકી મુદ્દલ પર ૧.૫% લેખે વ્યાજ શરૂ થશે.'
                            : '💡 હિસાબ: સભ્યને પૂરા ₹${loanAmount.toInt()} હાથમાં અપાશે. સભ્યના ખાતે ₹${loanAmount.toInt()} લોન તરીકે લખાશે. આવતા મહિનાથી ૧.૫% લેખે વ્યાજ શરૂ થશે.',
                        style: const TextStyle(fontSize: 11, color: AppTheme.textDark, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : _handleDisburse,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Disburse Loan (ધિરાણ આપો)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
