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
  const JoinMandalPage({super.key});

  @override
  ConsumerState<JoinMandalPage> createState() => _JoinMandalPageState();
}

class _JoinMandalPageState extends ConsumerState<JoinMandalPage> {
  final _codeController = TextEditingController();
  final _unitsController = TextEditingController(text: '1');
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void dispose() {
    _codeController.dispose();
    _unitsController.dispose();
    super.dispose();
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
        inviteCode: _codeController.text.trim(),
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
        // PENDING fresh request or resent request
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
                onPressed: () {
                  Navigator.pop(ctx);
                },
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final requestsAsync = ref.watch(myJoinRequestsProvider);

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
                    'Submitting a code sends a join request to the Mandal Admin. You will be added once approved.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Invite Code (ઈન્વાઈટ કોડ)',
                      prefixIcon: Icon(Icons.key),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter code' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _unitsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Number of Names / Units (તમારે કેટલા નામ રાખવા છે)',
                      prefixIcon: Icon(Icons.format_list_numbered),
                      helperText: 'e.g. 3 names = ₹3,000 monthly contribution',
                    ),
                    validator: (v) {
                      final num = int.tryParse(v ?? '');
                      if (num == null || num < 1) return 'Must be at least 1 unit';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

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
                    label: const Text('Send Join Request to Admin'),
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
                              'Requested: ${req.unitsCount} Units (₹${(req.unitsCount * 1000).toInt()}/mo)',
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
                                    _codeController.text = req.mandalId == 'mandal-1' ? 'FRIENDS-2026' : 'PATEL-2026';
                                    _unitsController.text = req.unitsCount.toString();
                                    _handleJoin();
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
}
