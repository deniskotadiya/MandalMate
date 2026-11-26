import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/repository_provider.dart';

class CreateMandalPage extends ConsumerStatefulWidget {
  const CreateMandalPage({super.key});

  @override
  ConsumerState<CreateMandalPage> createState() => _CreateMandalPageState();
}

class _CreateMandalPageState extends ConsumerState<CreateMandalPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'Navratri Bachat Mandal');
  final _baseAmountController = TextEditingController(text: '1000');
  final _interestRateController = TextEditingController(text: '1.5');
  final _meetingDayController = TextEditingController(text: '10');
  final _adminUnitsController = TextEditingController(text: '5');
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _baseAmountController.dispose();
    _interestRateController.dispose();
    _meetingDayController.dispose();
    _adminUnitsController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);
      final mandal = await repo.createMandal(
        name: _nameController.text.trim(),
        baseUnitAmount: double.parse(_baseAmountController.text.trim()),
        monthlyInterestRate: double.parse(_interestRateController.text.trim()),
        defaultMeetingDay: int.parse(_meetingDayController.text.trim()),
        adminUnits: int.parse(_adminUnitsController.text.trim()),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Mandal created successfully! Invite Code: ${mandal.inviteCode}'),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating mandal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Mandal (નવું મંડળ બનાવો)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mandal Rules & Configuration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
              ),
              const SizedBox(height: 6),
              Text(
                'Configure base monthly amount, interest rate, and your personal units.',
                style: TextStyle(fontSize: 13, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted),
              ),
              const SizedBox(height: 20),

              // Mandal Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Mandal Name (મંડળનું નામ)',
                  hintText: 'e.g. Shree Ram Bachat Mandal',
                  prefixIcon: Icon(Icons.groups_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Base Amount Per Name
              TextFormField(
                controller: _baseAmountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Base Amount Per Name / Unit (દર મહિને પ્રતિ નામ)',
                  prefixText: '₹ ',
                  prefixIcon: Icon(Icons.currency_rupee),
                  helperText: 'Standard monthly contribution per share (e.g. ₹1000)',
                ),
                validator: (val) {
                  final num = double.tryParse(val ?? '');
                  if (num == null || num <= 0) return 'Enter valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Monthly Interest Rate (Editable per user request)
              TextFormField(
                controller: _interestRateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly Loan Interest Rate (%) (માસિક વ્યાજ દર)',
                  suffixText: '% per month',
                  prefixIcon: Icon(Icons.percent),
                  helperText: 'Admin can set custom rate (e.g. 1.5% = ₹1.50 per ₹100/mo)',
                ),
                validator: (val) {
                  final num = double.tryParse(val ?? '');
                  if (num == null || num < 0) return 'Enter valid interest rate';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Meeting Day of Month
              TextFormField(
                controller: _meetingDayController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Default Meeting / Collection Day of Month',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  helperText: 'e.g. 10th of every month',
                ),
                validator: (val) {
                  final day = int.tryParse(val ?? '');
                  if (day == null || day < 1 || day > 31) return 'Enter day between 1 and 31';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Admin's own units / names
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softGold,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.accentGold.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.stars, color: AppTheme.accentGold, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Admin Personal Participation',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'As the Admin running this mandal, how many names (units) will you personally take?',
                      style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textDark),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _adminUnitsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Your Names / Units Count (તમારા નામોની સંખ્યા)',
                        prefixIcon: Icon(Icons.person_add_alt),
                        helperText: 'e.g. 5 names = ₹5,000 monthly contribution',
                      ),
                      validator: (val) {
                        final u = int.tryParse(val ?? '');
                        if (u == null || u < 0) return 'Enter valid count (0 or more)';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isLoading ? null : _handleCreate,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Create Mandal & Get Invite Code'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
