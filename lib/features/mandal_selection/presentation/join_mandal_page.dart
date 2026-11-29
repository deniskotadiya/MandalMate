import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/join_request_model.dart';
import '../../../data/repositories/repository_provider.dart';
import 'mandal_selection_page.dart';

final myJoinRequestsProvider = FutureProvider.autoDispose<List<JoinRequestModel>>((ref) {
  final repo = ref.watch(mandalRepositoryProvider);
  return repo.getMyJoinRequests();
});

class JoinMandalPage extends ConsumerStatefulWidget {
  const JoinMandalPage({super.key, this.initialCode});
  final String? initialCode;

  @override
  ConsumerState<JoinMandalPage> createState() => _JoinMandalPageState();
}

class _JoinMandalPageState extends ConsumerState<JoinMandalPage> {
  final _codeController = TextEditingController();
  final _unitsController = TextEditingController(text: '1');
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _isLookingUp = false;
  String? _lookupError;
  Map<String, dynamic>? _previewData;

  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null && widget.initialCode!.trim().isNotEmpty) {
      _codeController.text = widget.initialCode!.trim().toUpperCase();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _lookupCode(_codeController.text);
      });
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _unitsController.dispose();
    super.dispose();
  }

  Future<void> _lookupCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      setState(() {
        _previewData = null;
        _lookupError = null;
      });
      return;
    }

    setState(() {
      _isLookingUp = true;
      _lookupError = null;
      _previewData = null;
    });

    try {
      final repo = ref.read(mandalRepositoryProvider);
      final res = await repo.getMandalPreviewByCode(cleanCode);
      if (mounted) {
        setState(() {
          _previewData = res['mandal'] as Map<String, dynamic>?;
          _isLookingUp = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLookingUp = false;
          _lookupError = 'Mandal not found with code "$cleanCode". Please verify with your admin.';
          _previewData = null;
        });
      }
    }
  }

  Future<void> _handleJoin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    try {
      final repo = ref.read(mandalRepositoryProvider);
      final result = await repo.joinMandalByCode(
        inviteCode: _codeController.text.trim().toUpperCase(),
        unitsCount: int.parse(_unitsController.text.trim()),
      );

      ref.refresh(myJoinRequestsProvider);
      ref.invalidate(mandalsListProvider);

      if (!mounted) return;

      if (result.isAlreadyMember) {
        setState(() {
          _isSuccess = true;
          _statusMessage = result.message;
        });
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: AppTheme.primaryGreen),
                SizedBox(width: 8),
                Text('Already a Member'),
              ],
            ),
            content: Text(result.message),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (result.mandal != null) {
                    context.push('/mandal/${result.mandal!.id}');
                  }
                },
                child: const Text('Open Mandal'),
              ),
            ],
          ),
        );
      } else if (result.isAlreadyRequested) {
        setState(() {
          _isSuccess = false;
          _statusMessage = result.message;
        });
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.hourglass_top, color: Colors.orange),
                SizedBox(width: 8),
                Text('Request Pending'),
              ],
            ),
            content: Text(result.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      } else {
        setState(() {
          _isSuccess = true;
          _statusMessage = result.message;
        });
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.send_rounded, color: AppTheme.primaryGreen),
                SizedBox(width: 8),
                Text('Request Sent!'),
              ],
            ),
            content: Text(result.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Understood'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final err = e.toString().replaceFirst('Exception: ', '');
        setState(() {
          _isSuccess = false;
          _statusMessage = err;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _incrementUnits() {
    final current = int.tryParse(_unitsController.text) ?? 1;
    setState(() {
      _unitsController.text = (current + 1).toString();
    });
  }

  void _decrementUnits() {
    final current = int.tryParse(_unitsController.text) ?? 1;
    if (current > 1) {
      setState(() {
        _unitsController.text = (current - 1).toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final requestsAsync = ref.watch(myJoinRequestsProvider);
    final units = int.tryParse(_unitsController.text) ?? 1;
    final baseAmount = (_previewData?['baseUnitAmount'] as num?)?.toDouble();
    final totalMonthly = baseAmount != null ? units * baseAmount : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Join Mandal (મંડળમાં જોડાઓ)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter Mandal Invite Code',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enter the code received from your Mandal Admin or opened via invite link.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _codeController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Invite Code (ઈન્વાઈટ કોડ)',
                            prefixIcon: Icon(Icons.key),
                            hintText: 'e.g. MM-A1B2C',
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Enter invite code' : null,
                          onFieldSubmitted: (val) => _lookupCode(val),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.primaryGreen, width: 1.5),
                              foregroundColor: AppTheme.primaryGreen,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: _isLookingUp ? null : () => _lookupCode(_codeController.text),
                            child: _isLookingUp
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Lookup'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Lookup Error
                  if (_lookupError != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppTheme.alertRed, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _lookupError!,
                              style: const TextStyle(color: AppTheme.alertRed, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Mandal Preview Card
                  if (_previewData != null) ...[
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: AppTheme.primaryGreen.withOpacity(0.3), width: 1.5),
                      ),
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0FDF4),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryGreen.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.groups, color: AppTheme.primaryGreen, size: 26),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _previewData!['name'] ?? 'Mandal',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Code: ${_previewData!['inviteCode'] ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textMuted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryGreen,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'VERIFIED',
                                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _previewItem('Per Unit', '₹${(baseAmount ?? 0).toInt()}/mo'),
                                _previewItem('Interest', '${_previewData!['monthlyInterestRate'] ?? 1.5}%'),
                                _previewItem('Meeting Day', '${_previewData!['defaultMeetingDay'] ?? 10}th'),
                                _previewItem('Members', '${_previewData!['memberCount'] ?? 0}'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Units selector
                  Text(
                    'Select Your Names / Units (તમારે કેટલા નામ રાખવા છે):',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: _decrementUnits,
                        icon: const Icon(Icons.remove),
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 70,
                        child: TextFormField(
                          controller: _unitsController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final num = int.tryParse(v ?? '');
                            if (num == null || num < 1) return 'Min 1';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.outlined(
                        onPressed: _incrementUnits,
                        icon: const Icon(Icons.add),
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: totalMonthly != null
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Monthly: ₹${totalMonthly.toInt()}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Text(
                                      '₹${baseAmount!.toInt()} × $units ${units == 1 ? 'Unit' : 'Units'}',
                                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$units ${units == 1 ? 'Unit' : 'Units'} (નામ)',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    const Text(
                                      'Monthly rate set by Mandal',
                                      style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  if (_statusMessage != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isSuccess ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _isSuccess ? Colors.green.shade300 : Colors.red.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isSuccess ? Icons.check_circle : Icons.error_outline,
                            color: _isSuccess ? AppTheme.primaryGreen : AppTheme.alertRed,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: TextStyle(
                                color: _isSuccess ? Colors.green.shade900 : AppTheme.alertRed,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _handleJoin,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                    label: const Text('Send Join Request to Admin (એડમિનને વિનંતી મોકલો)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // Section: My Sent Requests
            const Divider(),
            const SizedBox(height: 12),
            const Text(
              'My Sent Join Requests (મારી મોકલેલી વિનંતીઓ)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            requestsAsync.when(
              data: (requests) {
                if (requests.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    alignment: Alignment.center,
                    child: Text(
                      'No join requests sent yet.',
                      style: TextStyle(color: isDark ? Colors.white60 : AppTheme.textMuted, fontSize: 13),
                    ),
                  );
                }

                return Column(
                  children: requests.map((req) {
                    Color badgeBg;
                    Color badgeText;
                    String statusLabel;
                    IconData statusIcon;

                    if (req.isAccepted) {
                      badgeBg = Colors.green.shade50;
                      badgeText = Colors.green.shade800;
                      statusLabel = 'Approved (સ્વીકાર્યું)';
                      statusIcon = Icons.check_circle;
                    } else if (req.isRejected) {
                      badgeBg = Colors.red.shade50;
                      badgeText = Colors.red.shade800;
                      statusLabel = 'Rejected (નામંજૂર)';
                      statusIcon = Icons.cancel;
                    } else {
                      badgeBg = Colors.orange.shade50;
                      badgeText = Colors.orange.shade800;
                      statusLabel = 'Pending Admin Approval (બાકી છે)';
                      statusIcon = Icons.hourglass_top;
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    req.mandalName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(statusIcon, size: 14, color: badgeText),
                                      const SizedBox(width: 4),
                                      Text(
                                        statusLabel,
                                        style: TextStyle(
                                          color: badgeText,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Requested: ${req.unitsCount} ${req.unitsCount == 1 ? 'Unit' : 'Units'} (નામ)',
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.white70 : AppTheme.textDark,
                              ),
                            ),
                            if (req.isRejected) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () {
                                    _unitsController.text = req.unitsCount.toString();
                                    if (_codeController.text.trim().isNotEmpty) {
                                      _lookupCode(_codeController.text.trim());
                                    }
                                  },
                                  icon: const Icon(Icons.refresh, size: 16),
                                  label: const Text('Resend Request'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
        ),
      ],
    );
  }
}
