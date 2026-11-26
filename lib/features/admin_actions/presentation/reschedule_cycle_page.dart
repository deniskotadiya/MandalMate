import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../notifications/data/notifications_provider.dart';
import '../../dashboard/presentation/mandal_home_page.dart';

class RescheduleCyclePage extends ConsumerStatefulWidget {
  const RescheduleCyclePage({super.key, required this.mandalId});
  final String mandalId;

  @override
  ConsumerState<RescheduleCyclePage> createState() => _RescheduleCyclePageState();
}

class _RescheduleCyclePageState extends ConsumerState<RescheduleCyclePage> {
  DateTime _newDate = DateTime.now().add(const Duration(days: 5));
  bool _isDoubleMonth = false;
  final _notesController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSave(String cycleId) async {
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);
      await repo.rescheduleCycle(
        mandalId: widget.mandalId,
        cycleId: cycleId,
        newMeetingDate: _newDate,
        multiplier: _isDoubleMonth ? 2 : 1,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      ref.read(notificationsProvider.notifier).addNotification(
        mandalId: widget.mandalId,
        title: _isDoubleMonth ? '⚠️ 2X Double Amount Announced' : '📅 Meeting Date Changed',
        message: _isDoubleMonth
            ? 'Admin announced 2X double submission advance! Meeting on ${DateFormat("dd MMM yyyy").format(_newDate)}. ${_notesController.text.trim()}'
            : 'Admin changed collection date to ${DateFormat("dd MMM yyyy").format(_newDate)}. ${_notesController.text.trim()}',
        type: _isDoubleMonth ? 'DOUBLE_AMOUNT' : 'DATE_CHANGED',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Meeting details & double month updated successfully!'),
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
    final cycleAsync = ref.watch(currentCycleProvider(widget.mandalId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meeting & Multiplier Settings'),
      ),
      body: cycleAsync.when(
        data: (cycle) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Change Meeting Date (તારીખ બદલો)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Admin can postpone or advance the monthly meeting date.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 16),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.event, color: AppTheme.primaryGreen),
                    title: const Text('Scheduled Meeting Date'),
                    subtitle: Text(
                      DateFormat('EEEE, dd MMMM yyyy').format(_newDate),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _newDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now().add(const Duration(days: 120)),
                        );
                        if (picked != null) setState(() => _newDate = picked);
                      },
                      child: const Text('Pick Date'),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Double Month Submission Toggle
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isDoubleMonth ? AppTheme.softGold : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isDoubleMonth ? AppTheme.accentGold : const Color(0xFFE5E7EB),
                      width: _isDoubleMonth ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.stars,
                            color: _isDoubleMonth ? AppTheme.accentGold : Colors.grey,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Double Submission Month (ડબલ મહિનો)',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                Text(
                                  'Members submit 2 months money in advance (e.g. Diwali festival advance)',
                                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _isDoubleMonth,
                            activeColor: AppTheme.accentGold,
                            onChanged: (val) {
                              setState(() {
                                _isDoubleMonth = val;
                                if (val && _notesController.text.isEmpty) {
                                  _notesController.text = '2x Double submission advance for festival';
                                }
                              });
                            },
                          ),
                        ],
                      ),
                      if (_isDoubleMonth)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '💡 Every member\'s dues will automatically double (e.g. 5 names = ₹10,000 instead of ₹5,000).',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Notice to Members
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Meeting Announcement / Note for Members',
                    hintText: 'e.g. Meeting postponed to 15th due to public holiday',
                  ),
                ),
                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _isLoading ? null : () => _handleSave(cycle.id),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Save & Notify Members (સેવ કરો)'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
