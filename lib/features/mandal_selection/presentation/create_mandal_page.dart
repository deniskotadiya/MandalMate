import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/ads/ad_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/repository_provider.dart';

class ExistingMemberEntry {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController unitsController = TextEditingController(text: '1');
  final TextEditingController loanController = TextEditingController(text: '0');

  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    unitsController.dispose();
    loanController.dispose();
  }
}

class CreateMandalPage extends ConsumerStatefulWidget {
  const CreateMandalPage({super.key});

  @override
  ConsumerState<CreateMandalPage> createState() => _CreateMandalPageState();
}

class _CreateMandalPageState extends ConsumerState<CreateMandalPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _baseAmountController = TextEditingController(text: '1000');
  final _interestRateController = TextEditingController(text: '1.5');
  final _meetingDayController = TextEditingController(text: '10');
  final _adminUnitsController = TextEditingController(text: '1');

  // Ongoing Mandal specific fields
  bool _isOngoing = false;
  DateTime? _startedDate;
  final _cycleNumberController = TextEditingController(text: '1');
  final _previousPoolController = TextEditingController(text: '0');
  final _previousInterestController = TextEditingController(text: '0');
  final List<ExistingMemberEntry> _oldMembers = [];

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _baseAmountController.dispose();
    _interestRateController.dispose();
    _meetingDayController.dispose();
    _adminUnitsController.dispose();
    _cycleNumberController.dispose();
    _previousPoolController.dispose();
    _previousInterestController.dispose();
    for (final m in _oldMembers) {
      m.dispose();
    }
    super.dispose();
  }

  void _addOldMemberRow() {
    setState(() {
      _oldMembers.add(ExistingMemberEntry());
    });
  }

  void _removeOldMemberRow(int index) {
    setState(() {
      _oldMembers[index].dispose();
      _oldMembers.removeAt(index);
    });
  }

  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);

      final existingMembersData = _isOngoing
          ? _oldMembers
              .where((m) => m.nameController.text.trim().isNotEmpty)
              .map((m) => {
                    'name': m.nameController.text.trim(),
                    'phoneNumber': m.phoneController.text.trim(),
                    'unitsCount': int.tryParse(m.unitsController.text.trim()) ?? 1,
                    'activeLoanPrincipal': double.tryParse(m.loanController.text.trim()) ?? 0.0,
                  })
              .toList()
          : null;

      final mandal = await repo.createMandal(
        name: _nameController.text.trim(),
        baseUnitAmount: double.parse(_baseAmountController.text.trim()),
        monthlyInterestRate: double.parse(_interestRateController.text.trim()),
        defaultMeetingDay: int.parse(_meetingDayController.text.trim()),
        adminUnits: int.parse(_adminUnitsController.text.trim()),
        isOngoing: _isOngoing,
        startedAt: _startedDate?.toIso8601String(),
        currentCycleNumber: _isOngoing ? (int.tryParse(_cycleNumberController.text.trim()) ?? 1) : 1,
        previousCollectedPool: _isOngoing ? (double.tryParse(_previousPoolController.text.trim()) ?? 0.0) : 0.0,
        previousInterestEarned: _isOngoing ? (double.tryParse(_previousInterestController.text.trim()) ?? 0.0) : 0.0,
        existingMembers: existingMembersData,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Mandal created successfully! Invite Code: ${mandal.inviteCode}'),
          ),
        );
        context.pop();
        AdHelper.showInterstitialAd();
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
        title: const Text('Create Mandal (મંડળ બનાવો)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mandal Mode Toggle (New vs Already Running)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isOngoing = false),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !_isOngoing ? AppTheme.primaryGreen : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: !_isOngoing
                                ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))]
                                : null,
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.fiber_new, color: !_isOngoing ? Colors.white : Colors.grey, size: 20),
                                const SizedBox(width: 6),
                                Text(
                                  'New Mandal (નવું)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: !_isOngoing ? Colors.white : (isDark ? Colors.grey : AppTheme.textDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isOngoing = true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _isOngoing ? AppTheme.primaryGreen : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: _isOngoing
                                ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))]
                                : null,
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.history, color: _isOngoing ? Colors.white : Colors.grey, size: 20),
                                const SizedBox(width: 6),
                                Text(
                                  'Running (ચાલતું મંડળ)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _isOngoing ? Colors.white : (isDark ? Colors.grey : AppTheme.textDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (_isOngoing)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade400),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber.shade800, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'You can migrate an ongoing mandal! Enter previous savings, current cycle number, and existing member records.',
                          style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),

              Text(
                'Mandal Rules & Basic Info',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
              ),
              const SizedBox(height: 16),

              // Mandal Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Mandal Name (મંડળનું નામ)',
                  hintText: 'e.g. Sardar Patel Bachat Mandal',
                  prefixIcon: Icon(Icons.groups_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter mandal name' : null,
              ),
              const SizedBox(height: 16),

              // Base Amount Per Name
              TextFormField(
                controller: _baseAmountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Base Amount Per Unit (દર મહિને પ્રતિ નામ)',
                  prefixText: '₹ ',
                  prefixIcon: Icon(Icons.currency_rupee),
                  helperText: 'e.g. ₹1000 per month per unit',
                ),
                validator: (val) {
                  final num = double.tryParse(val ?? '');
                  if (num == null || num <= 0) return 'Enter valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Monthly Interest Rate
              TextFormField(
                controller: _interestRateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly Loan Interest Rate (%) (માસિક વ્યાજ દર)',
                  suffixText: '% per month',
                  prefixIcon: Icon(Icons.percent),
                  helperText: 'Monthly interest on remaining principal (e.g. 1.5%)',
                ),
                validator: (val) {
                  final num = double.tryParse(val ?? '');
                  if (num == null || num < 0) return 'Enter valid rate';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Meeting Day of Month
              TextFormField(
                controller: _meetingDayController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Meeting / Collection Day of Month (દર મહિનાની તારીખ)',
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

              // Admin's own units
              TextFormField(
                controller: _adminUnitsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Your Own Units Count (તમારા પોતાના નામોની સંખ્યા)',
                  prefixIcon: Icon(Icons.person_outline),
                  helperText: 'How many units will you take personally as Admin (e.g. 2)',
                ),
                validator: (val) {
                  final u = int.tryParse(val ?? '');
                  if (u == null || u < 0) return 'Enter valid count (0 or more)';
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // ==========================================
              // ONGOING RUNNING MANDAL SECTION
              // ==========================================
              if (_isOngoing) ...[
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Ongoing Mandal History & Details (ચાલતા મંડળની વિગતો)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.accentGold : AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 16),

                // Creation / Started Date
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _startedDate ?? DateTime.now().subtract(const Duration(days: 180)),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() => _startedDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Mandal Creation / Started Date (મંડળ શરૂ થયાની તારીખ)',
                      prefixIcon: Icon(Icons.event),
                    ),
                    child: Text(
                      _startedDate != null
                          ? DateFormat('dd MMM yyyy').format(_startedDate!)
                          : 'Select Start Date (તારીખ પસંદ કરો)',
                      style: TextStyle(
                        color: _startedDate != null ? null : Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cycleNumberController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Current Cycle # (હપ્તો)',
                          helperText: 'e.g. Cycle 8',
                        ),
                        validator: (val) {
                          final c = int.tryParse(val ?? '');
                          if (c == null || c < 1) return 'Min 1';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _previousPoolController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Savings Pool So Far',
                          prefixText: '₹ ',
                          helperText: 'Total collected',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _previousInterestController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total Interest Earned So Far (કુલ ઉપજેલું વ્યાજ)',
                    prefixText: '₹ ',
                    prefixIcon: Icon(Icons.savings_outlined),
                  ),
                ),
                const SizedBox(height: 24),

                // Existing Members List Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Existing Members (${_oldMembers.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _addOldMemberRow,
                      icon: const Icon(Icons.person_add, size: 18),
                      label: const Text('+ Add Member'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (_oldMembers.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: const Center(
                      child: Text(
                        'No existing members added yet.\nTap "+ Add Member" to enter running members, units, and active loans.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),

                ...List.generate(_oldMembers.length, (idx) {
                  final entry = _oldMembers[idx];
                  return Container(
                    key: ValueKey(entry),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Member #${idx + 1}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _removeOldMemberRow(idx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: entry.nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name (પૂરું નામ)',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: entry.phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'Mobile Number',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: entry.unitsController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Units (નામ)',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: entry.loanController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Active Loan Principal (બાકી લોન મુદ્દલ)',
                            prefixText: '₹ ',
                            isDense: true,
                            helperText: 'Leave 0 if no active loan currently',
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),
              ],

              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _handleCreate,
                child: _isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(_isOngoing ? 'Save & Start Ongoing Mandal' : 'Create Mandal & Get Invite Code'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
