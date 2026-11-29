import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/loan_model.dart';
import '../../../data/repositories/repository_provider.dart';

final activeLoansProvider =
    FutureProvider.family.autoDispose<List<LoanModel>, String>((ref, id) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getActiveLoans(id);
});

class RepayLoanPage extends ConsumerStatefulWidget {
  const RepayLoanPage({super.key, required this.mandalId});
  final String mandalId;

  @override
  ConsumerState<RepayLoanPage> createState() => _RepayLoanPageState();
}

class _RepayLoanPageState extends ConsumerState<RepayLoanPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedLoanId;
  final _interestController = TextEditingController();
  final _principalController = TextEditingController();
  final String _paymentMode = 'CASH';
  bool _isLoading = false;

  @override
  void dispose() {
    _interestController.dispose();
    _principalController.dispose();
    super.dispose();
  }

  void _onLoanSelected(LoanModel loan) {
    setState(() {
      _selectedLoanId = loan.id;
      _interestController.text = loan.currentMonthlyInterest.toInt().toString();
      _principalController.text = '0';
    });
  }

  Future<void> _handleRepayment() async {
    if (!_formKey.currentState!.validate() || _selectedLoanId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an active loan')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);
      await repo.repayLoan(
        mandalId: widget.mandalId,
        loanId: _selectedLoanId!,
        principalRepaid: double.parse(_principalController.text.trim()),
        interestRepaid: double.parse(_interestController.text.trim()),
        paymentMode: _paymentMode,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Loan repayment recorded successfully!'),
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
    final loansAsync = ref.watch(activeLoansProvider(widget.mandalId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan Repayment (વ્યાજ/મુદ્દલ જમા)'),
      ),
      body: loansAsync.when(
        data: (loans) {
          if (loans.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('No active loans found in this mandal.'),
              ),
            );
          }

          if (_selectedLoanId == null && loans.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _onLoanSelected(loans.first);
            });
          }

          final selectedLoan = loans.firstWhere(
            (l) => l.id == _selectedLoanId,
            orElse: () => loans.first,
          );

          final principalRepaid = double.tryParse(_principalController.text) ?? 0.0;
          final newRemaining = max(0.0, selectedLoan.remainingPrincipal - principalRepaid);
          final nextMonthInterest = newRemaining * (selectedLoan.monthlyInterestRate / 100.0);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select Active Loan', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: _selectedLoanId,
                    items: loans.map((l) {
                      return DropdownMenuItem<String>(
                        value: l.id,
                        child: Text('${l.memberName} (Bal: ₹${l.remainingPrincipal.toInt()})'),
                      );
                    }).toList(),
                    onChanged: (id) {
                      if (id != null) {
                        final l = loans.firstWhere((x) => x.id == id);
                        _onLoanSelected(l);
                      }
                    },
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.receipt)),
                  ),
                  const SizedBox(height: 16),

                  // Loan Current Status Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Current Remaining Principal:'),
                            Text(
                              '₹${selectedLoan.remainingPrincipal.toInt()}',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange.shade900),
                            ),
                          ],
                        ),
                        if (selectedLoan.deductUpfrontInterest && selectedLoan.upfrontInterestDeducted > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Original / In-Hand Cash:', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                              Text(
                                '₹${selectedLoan.originalPrincipal.toInt()} (In-Hand: ₹${selectedLoan.inHandAmount.toInt()})',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Monthly Interest (1.5%):'),
                            Text(
                              '₹${selectedLoan.currentMonthlyInterest.toInt()}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Interest Amount
                  TextFormField(
                    controller: _interestController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Interest Paid (વ્યાજ)',
                      prefixText: '₹ ',
                      prefixIcon: Icon(Icons.percent),
                    ),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n < 0) return 'Invalid amount';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Principal Repaid
                  TextFormField(
                    controller: _principalController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Principal Repaid (મુદ્દલ પરત)',
                      prefixText: '₹ ',
                      prefixIcon: const Icon(Icons.savings_outlined),
                      helperText: 'Borrower can repay any amount flexibly (e.g. ₹5,000, ₹10,000)',
                    ),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n < 0) return 'Invalid amount';
                      if (n > selectedLoan.remainingPrincipal) return 'Cannot exceed current principal';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Live Preview Box of New Balance and Next Month Interest
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.lightGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'After this payment:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• New Remaining Principal: ₹${newRemaining.toInt()}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '• Next Month Interest: ₹${nextMonthInterest.toInt()} (1.5% of ₹${newRemaining.toInt()})',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primaryGreen),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Payment Mode (Strictly Cash)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.payments_outlined, color: AppTheme.primaryGreen, size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Repayment Mode: CASH ONLY (રોકડ વ્યાજ/મુદ્દલ જમા)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryGreen),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleRepayment,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Record Repayment (જમા કરો)'),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
