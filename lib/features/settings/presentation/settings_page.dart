import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/repositories/repository_provider.dart';
import '../../auth/presentation/auth_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  void _showLanguageSelector(BuildContext context, WidgetRef ref, AppLanguage currentLang) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Choose App Language (ભાષા બદલો)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                ...AppLanguage.values.map((lang) {
                  final isSelected = lang == currentLang;
                  return ListTile(
                    leading: Text(lang.flag, style: const TextStyle(fontSize: 22)),
                    title: Text(
                      lang.nativeName,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(lang.label, style: const TextStyle(fontSize: 12)),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle, color: AppTheme.primaryGreen)
                        : null,
                    onTap: () {
                      ref.read(languageProvider.notifier).setLanguage(lang);
                      Navigator.pop(ctx);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final lang = ref.watch(languageProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.tr('settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppTheme.primaryGreen.withOpacity(0.12),
                    child: const Icon(Icons.person, size: 34, color: AppTheme.primaryGreen),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                user?.name ?? 'Member',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20, color: AppTheme.primaryGreen),
                              tooltip: 'Edit Profile Name',
                              onPressed: () => _showEditNameDialog(context, ref, user?.name ?? ''),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              user?.phoneNumber ?? '',
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 14),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.green.shade300),
                              ),
                              child: const Text(
                                'Verified',
                                style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Account Security Section
          const Text(
            'Account Security',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.lightGreen,
                    child: Icon(Icons.badge_outlined, color: AppTheme.primaryGreen, size: 20),
                  ),
                  title: const Text(
                    'Change Profile Name (પ્રોફાઇલ નામ બદલો)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    user != null ? 'Current: ${user.name}' : '',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () => _showEditNameDialog(context, ref, user?.name ?? ''),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.lightGreen,
                    child: Icon(Icons.phone_android, color: AppTheme.primaryGreen, size: 20),
                  ),
                  title: const Text(
                    'Change Phone Number',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    user != null ? 'Current: ${user.phoneNumber}' : '',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () {
                    context.push('/settings/change-phone');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF0FDF4),
                    child: Icon(Icons.payments_outlined, color: AppTheme.primaryGreen, size: 20),
                  ),
                  title: const Text(
                    'Contribution & Payout Mode',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Offline Cash Only (રોકડ વ્યવહાર)',
                    style: TextStyle(fontSize: 12, color: AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.check_circle, size: 18, color: AppTheme.primaryGreen),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // App Preferences
          const Text(
            'Preferences & Theme',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                // Language Switcher Tile
                ListTile(
                  leading: const Icon(Icons.translate, color: AppTheme.accentGold),
                  title: Text(lang.tr('changeLanguage')),
                  subtitle: Text('${lang.nativeName} (${lang.label})'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${lang.flag} Change',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  onTap: () => _showLanguageSelector(context, ref, lang),
                ),
                const Divider(height: 1),

                // Dark Mode Switch Tile
                SwitchListTile(
                  secondary: Icon(
                    isDarkMode ? Icons.dark_mode : Icons.light_mode,
                    color: isDarkMode ? AppTheme.accentGold : Colors.orange,
                  ),
                  title: Text(lang.tr('themeMode')),
                  subtitle: Text(isDarkMode ? 'Dark Forest Emerald Theme' : 'Light Clean Theme'),
                  value: isDarkMode,
                  onChanged: (val) {
                    ref.read(themeModeProvider.notifier).toggleTheme();
                  },
                ),
                const Divider(height: 1),

                // View Onboarding Walkthrough again
                ListTile(
                  leading: const Icon(Icons.school_outlined, color: Colors.blue),
                  title: const Text('Mandal Guide Walkthrough'),
                  subtitle: const Text('View the 5-step onboarding guide again'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () => context.push('/onboarding'),
                ),
                const Divider(height: 1),

                // Backend Server URL Setting
                ListTile(
                  leading: const Icon(Icons.dns_outlined, color: AppTheme.primaryGreen),
                  title: const Text(
                    'Backend Server URL (સર્વર IP)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    ref.watch(apiClientProvider).currentBaseUrl,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () => _showChangeServerUrlDialog(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Logout Button
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.alertRed,
              side: const BorderSide(color: AppTheme.alertRed),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
              context.go('/auth/login');
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log Out (બહાર નીકળો)'),
          ),
          const SizedBox(height: 16),

          // Delete Account Button (Apple & Google Play Store Compliance)
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.alertRed,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: () => _showDeleteAccountDialog(context, ref),
            icon: const Icon(Icons.delete_forever_outlined, size: 20),
            label: Text(
              lang.tr('deleteAccount'),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
    final lang = ref.read(languageProvider);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.alertRed, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                lang.tr('deleteAccountTitle'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.tr('deleteAccountWarning'),
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.alertRed, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All your active mandal records, units, and saved profile data will be permanently wiped.',
                      style: TextStyle(color: AppTheme.alertRed, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(lang.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.alertRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref.read(authProvider.notifier).deleteAccount();
              if (context.mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.grey.shade900,
                      content: Text(lang.tr('deleteAccountSuccess')),
                    ),
                  );
                  context.go('/auth/login');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: AppTheme.alertRed,
                      content: Text(ref.read(authProvider).error ?? 'Failed to delete account.'),
                    ),
                  );
                }
              }
            },
            child: Text(lang.tr('confirmDelete')),
          ),
        ],
      ),
    );
  }

  void _showEditNameDialog(BuildContext context, WidgetRef ref, String currentName) {
    final controller = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.edit, color: AppTheme.primaryGreen, size: 22),
                  SizedBox(width: 8),
                  Text('Change Profile Name', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter your new profile name. This name will appear on all your mandals & passbooks.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full Name (પૂરું નામ)',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);
                          final success = await ref
                              .read(authProvider.notifier)
                              .updateProfileName(controller.text.trim());
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.primaryGreen,
                                  content: Text('Profile name updated to "${controller.text.trim()}"!'),
                                ),
                              );
                            } else {
                              final err = ref.read(authProvider).error ?? 'Failed to update name';
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.alertRed,
                                  content: Text(err),
                                ),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Save (સાચવો)'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangeServerUrlDialog(BuildContext context, WidgetRef ref) {
    final client = ref.read(apiClientProvider);
    final controller = TextEditingController(text: client.currentBaseUrl);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.dns_outlined, color: AppTheme.primaryGreen, size: 22),
              SizedBox(width: 8),
              Text('Server URL (સર્વર IP)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Configure the IP address of your machine running the backend server.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  prefixIcon: Icon(Icons.link),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              const Text('Quick Presets:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ActionChip(
                    label: const Text('Wi-Fi (192.168.1.4)', style: TextStyle(fontSize: 11)),
                    onPressed: () => controller.text = 'http://192.168.1.4:3000/api/v1',
                  ),
                  ActionChip(
                    label: const Text('USB (127.0.0.1)', style: TextStyle(fontSize: 11)),
                    onPressed: () => controller.text = 'http://127.0.0.1:3000/api/v1',
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newUrl = controller.text.trim();
                if (newUrl.isNotEmpty) {
                  await client.setBaseUrl(newUrl);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.primaryGreen,
                        content: Text('Server URL updated to $newUrl!'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
