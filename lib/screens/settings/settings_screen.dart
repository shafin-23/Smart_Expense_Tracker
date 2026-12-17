import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/app_preferences_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/notification_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notificationsEnabled = false;
  bool _isUpdatingNotifications = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? false;
    });
  }

  Future<void> _changeCurrency() async {
    final currentCurrency = ref.read(appPreferencesProvider).currency;

    final selectedCurrency = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Select Currency'),
          content: RadioGroup<String>(
            groupValue: currentCurrency,
            onChanged: (value) {
              if (value != null) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: AppPreferences.supportedCurrencies.map((currency) {
                return RadioListTile<String>(
                  title: Text(currency),
                  value: currency,
                );
              }).toList(),
            ),
          ),
        );
      },
    );

    if (selectedCurrency == null || !mounted) return;

    await ref
        .read(appPreferencesProvider.notifier)
        .updateCurrency(selectedCurrency);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Currency updated successfully')),
    );
  }

  Future<void> _editProfile() async {
    final currentName = ref.read(appPreferencesProvider).profileName;
    final controller = TextEditingController(text: currentName);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 30,
            decoration: const InputDecoration(
              labelText: 'Your Name',
              hintText: 'Enter your name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newName == null || !mounted) return;

    await ref.read(appPreferencesProvider.notifier).updateProfileName(newName);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully')),
    );
  }

  Future<void> _toggleNotifications(bool value) async {
    if (_isUpdatingNotifications) return;

    setState(() => _isUpdatingNotifications = true);

    try {
      if (value) {
        final enabled = await NotificationService.enableNotifications();
        if (!enabled) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notification permission was not granted.'),
            ),
          );
          return;
        }
      } else {
        await NotificationService.disableNotifications();
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifications_enabled', value);

      if (!mounted) return;
      setState(() => _notificationsEnabled = value);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value ? 'Notifications enabled' : 'Notifications disabled',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Notification error: $e'),
          backgroundColor: AppColors.expense,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingNotifications = false);
      }
    }
  }

  Future<void> _confirmSignOut() async {
    final isCloud = ref.read(authProvider).isCloudUser;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isCloud ? 'Sign Out?' : 'Switch to Sign In?'),
        content: Text(
          isCloud
              ? 'Your data stays safely synced in the cloud. Sign back in anytime with your email or phone and password.'
              : 'You can sign in or create a cloud account to sync your financial history across devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isCloud ? AppColors.expense : AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isCloud ? 'Sign Out' : 'Continue'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(authProvider.notifier).signOut();
  }

  void _showPrivacyPolicy() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const Text(
          'Smart Expense Tracker securely stores your financial records '
          'in your private cloud account (when signed in) or locally on '
          'your device (in Guest Mode). Your data is isolated to your '
          'account and never shared with third parties.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Help & Support'),
        content: const Text(
          'How to use Smart Expense Tracker:\n\n'
          '1. Sign in with your email or phone number + password to sync across devices.\n'
          '2. Add income and expenses using the + button.\n'
          '3. Track monthly trends and charts on Home & Analytics.\n'
          '4. Set category limits on Budget to receive instant limit-crossed alerts.\n'
          '5. Customize currency, theme, and reminders in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Smart Expense Tracker',
      applicationVersion: '1.0.0',
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/images/app_logo.png',
          height: 44,
          width: 44,
          fit: BoxFit.cover,
        ),
      ),
      applicationLegalese: '© 2026 Smart Expense Tracker',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final primary = Theme.of(context).colorScheme.primary;
    final preferences = ref.watch(appPreferencesProvider);
    final themeMode = ref.watch(themeProvider);
    final authState = ref.watch(authProvider);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Settings',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your account, sync, and preferences',
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 22),

            // Account & Profile Section
            _sectionTitle('Account'),
            const SizedBox(height: 10),
            _settingsCard(
              context,
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: primary.withValues(alpha: 0.14),
                      child: Icon(Icons.person_outline_rounded, color: primary),
                    ),
                    title: Text(
                      preferences.profileName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      authState.user?.displayContact ?? 'Local Guest Account',
                    ),
                    trailing: const Icon(Icons.edit_outlined, size: 20),
                    onTap: _editProfile,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      authState.isCloudUser
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_off_rounded,
                      color: authState.isCloudUser
                          ? AppColors.income
                          : colors.textSecondary,
                    ),
                    title: Text(
                      authState.isCloudUser
                          ? 'Cloud Sync Active'
                          : 'Guest Mode (Local Only)',
                    ),
                    subtitle: Text(
                      authState.isCloudUser
                          ? 'Your transactions & budgets are backed up to Firebase'
                          : 'Sign in with email or phone to sync across devices',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      authState.isCloudUser
                          ? Icons.logout_rounded
                          : Icons.login_rounded,
                      color: authState.isCloudUser
                          ? AppColors.expense
                          : primary,
                    ),
                    title: Text(
                      authState.isCloudUser
                          ? 'Sign Out'
                          : 'Sign In / Create Account',
                      style: TextStyle(
                        color: authState.isCloudUser
                            ? AppColors.expense
                            : primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: _confirmSignOut,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Preferences Section
            _sectionTitle('Preferences'),
            const SizedBox(height: 10),
            _settingsCard(
              context,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.currency_exchange_rounded, color: primary),
                    title: const Text('Currency'),
                    subtitle: Text(preferences.currency),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _changeCurrency,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(Icons.dark_mode_outlined, color: primary),
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Switch between light & dark theme'),
                    value: themeMode == ThemeMode.dark,
                    onChanged: (value) {
                      ref.read(themeProvider.notifier).toggleTheme(value);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary:
                        Icon(Icons.notifications_outlined, color: primary),
                    title: const Text('Notifications'),
                    subtitle: const Text(
                      'Daily reminders & budget limit alerts',
                    ),
                    value: _notificationsEnabled,
                    onChanged:
                        _isUpdatingNotifications ? null : _toggleNotifications,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // General Section
            _sectionTitle('General'),
            const SizedBox(height: 10),
            _settingsCard(
              context,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.privacy_tip_outlined, color: primary),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showPrivacyPolicy,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.help_outline_rounded, color: primary),
                    title: const Text('Help & Support'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showHelp,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.info_outline_rounded, color: primary),
                    title: const Text('About'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showAbout,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),
            Center(
              child: Text(
                'Smart Expense Tracker v1.0.0',
                style: TextStyle(
                  color: colors.textSecondary.withValues(alpha: 0.75),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
    );
  }

  /// Uses [Material] instead of [Container] with a colored [BoxDecoration]
  /// so [ListTile] ink splashes render cleanly without Flutter assertions.
  Widget _settingsCard(BuildContext context, {required Widget child}) {
    final colors = context.appColors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
