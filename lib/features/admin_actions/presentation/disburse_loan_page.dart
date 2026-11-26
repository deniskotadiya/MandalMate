import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../notifications/data/notifications_provider.dart';
import '../../dashboard/presentation/mandal_home_page.dart';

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
      await repo.disburseLoan(
        mandalId: widget.mandalId,
        memberId: _selectedMemberId!,
        amount: double.parse(_amountController.text.trim()),
        monthlyInterestRate: double.parse(_interestRateController.text.trim()),
        disbursedDate: _disbursedDate,
      );

      ref.read(notificationsProvider.notifier).addNotification(
        mandalId: widget.mandalId,
        title: '💰 New Loan Disbursed',
        message: 'A loan of ₹${_amountController.text.trim()} was disbursed at ${_interestRateController.text.trim()}% monthly interest.',
        type: 'LOAN_DISBURSED',
      );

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

              // Monthly Interest Live Preview Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.softGold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentGold.withOpacity(0.5)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly Interest to Pay:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text(
                          '₹${monthlyInterest.toInt()} / month',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.accentGold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'As per Mandal rules: When borrower partially repays principal, monthly interest automatically drops to 1.5% of the remaining balance.',
                      style: TextStyle(fontSize: 11, color: AppTheme.textDark),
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
