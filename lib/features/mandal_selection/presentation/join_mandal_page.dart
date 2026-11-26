import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/repository_provider.dart';

class JoinMandalPage extends ConsumerStatefulWidget {
  const JoinMandalPage({super.key});

  @override
  ConsumerState<JoinMandalPage> createState() => _JoinMandalPageState();
}

class _JoinMandalPageState extends ConsumerState<JoinMandalPage> {
  final _codeController = TextEditingController(text: 'FRIENDS-2026');
  final _unitsController = TextEditingController(text: '3');
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void dispose() {
    _codeController.dispose();
    _unitsController.dispose();
    super.dispose();
  }

  Future<void> _handleJoin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(mandalRepositoryProvider);
      final mandal = await repo.joinMandalByCode(
        inviteCode: _codeController.text.trim(),
        unitsCount: int.parse(_unitsController.text.trim()),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Joined ${mandal.name} successfully!'),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Join Mandal (મંડળમાં જોડાઓ)'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter Mandal Invite Code',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
              ),
              const SizedBox(height: 6),
              Text(
                'Ask your mandal admin for the group code (e.g. FRIENDS-2026).',
                style: TextStyle(fontSize: 13, color: isDark ? const Color(0xFFD1D5DB) : AppTheme.textMuted),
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
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isLoading ? null : _handleJoin,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Join Mandal Now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
