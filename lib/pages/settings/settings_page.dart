import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/pages/safe_module/safe_module_page.dart';
import 'package:the_meet_app/widgets/navigation/consistent_app_bar.dart';
import 'package:the_meet_app/pages/settings/theme_selector_page.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Notification settings - assuming default values for now
  bool _pushEnabled = true;
  bool _meetRemindersEnabled = true;
  bool _newMeetAlertsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const ConsistentAppBar(
        title: 'Settings',
      ),
      body: Stack(
        children: [
          // Decorative background elements
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondary.withOpacity(0.05),
              ),
            ),
          ),
          // Main content
          ListView(
            children: <Widget>[
              const SizedBox(height: 8),
              _buildSectionTitle(context, 'Appearance'),
              _buildSettingCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.palette_outlined,
                        color: theme.colorScheme.primary),
                      title: const Text('Theme'),
                      subtitle: const Text('Change university theme'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ThemeSelectorPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              _buildSectionTitle(context, 'Notifications'),
              _buildSettingCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: Icon(Icons.notifications_active_outlined,
                        color: theme.colorScheme.primary),
                      title: const Text('Push Notifications'),
                      value: _pushEnabled,
                      onChanged: (bool value) {
                        setState(() {
                          _pushEnabled = value;
                        });
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: Icon(Icons.event_available_outlined,
                        color: theme.colorScheme.primary),
                      title: const Text('Meet Reminders'),
                      value: _meetRemindersEnabled,
                      onChanged: (bool value) {
                        setState(() {
                          _meetRemindersEnabled = value;
                        });
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: Icon(Icons.new_releases_outlined,
                        color: theme.colorScheme.primary),
                      title: const Text('New Meet Alerts'),
                      value: _newMeetAlertsEnabled,
                      onChanged: (bool value) {
                        setState(() {
                          _newMeetAlertsEnabled = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              _buildSectionTitle(context, 'Safety'),
              _buildSettingCard(
                child: ListTile(
                  leading: Icon(Icons.shield_outlined,
                    color: theme.colorScheme.primary),
                  title: const Text('Safe Module'),
                  subtitle: const Text('Manage safety features'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SafeModuleScreen(),
                      ),
                    );
                  },
                ),
              ),
              _buildSectionTitle(context, 'Account'),
              _buildSettingCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.exit_to_app,
                        color: Colors.redAccent),
                      title: const Text('Sign Out'),
                      onTap: () => _showSignOutConfirmation(context, authProvider),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.delete_forever_outlined,
                        color: Colors.redAccent),
                      title: const Text('Delete Account'),
                      onTap: () => _showDeleteAccountConfirmation(context, authProvider),
                    ),
                  ],
                ),
              ),
              _buildSectionTitle(context, 'Help & Support'),
              _buildSettingCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.help_outline,
                        color: theme.colorScheme.primary),
                      title: const Text('Help Center'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showHelpSupportDialog(context, 'Help Center',
                        'FAQs and support articles.'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.feedback_outlined,
                        color: theme.colorScheme.primary),
                      title: const Text('Send Feedback'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showHelpSupportDialog(context, 'Send Feedback',
                        'Report an issue or suggest a feature.'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.info_outline,
                        color: theme.colorScheme.primary),
                      title: const Text('About'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showHelpSupportDialog(context, 'About The Meet App',
                        'Version 1.0.0\n© 2024 The Meet App Devs'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(
                    '© Copyright Echoless',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 12.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildSettingCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }



  void _showSignOutConfirmation(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text('Are you sure you want to sign out?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TextButton(
              child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                Navigator.of(dialogContext).pop(); // Close dialog
                await authProvider.signOut();
                // Ensure proper navigation after sign out, e.g., to login screen
                // This might involve checking mounted status if async operations are involved before navigation
                if (mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _showDeleteAccountConfirmation(BuildContext context, AuthProvider authProvider) {
    final TextEditingController passwordController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: !isLoading,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Delete Account'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                      'This action is irreversible. All your data will be permanently deleted. Please enter your password to confirm.'),
                  TextField(
                    controller: passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: isLoading ? null : () async {
                    if (passwordController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Password is required to delete account.')),
                      );
                      return;
                    }
                    setDialogState(() => isLoading = true);
                    try {
                      bool success = await authProvider.deleteUserAccount(passwordController.text); // Corrected method name
                      setDialogState(() => isLoading = false);

                      if (success) {
                        Navigator.of(dialogContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Account deleted successfully.')),
                        );
                        // Ensure proper navigation after account deletion
                        if (mounted) {
                           Navigator.of(context).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Failed to delete account. Check password or try again later.')),
                        );
                      }
                    } catch (e) {
                       setDialogState(() => isLoading = false);
                       ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: ${e.toString().replaceFirst("Exception: ", "")}')),
                       );
                    }
                  },
                  child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red)) : const Text('Delete'),
                ),
              ],
            );
          }
        );
      },
    ).then((_) => passwordController.dispose());
  }

  void _showHelpSupportDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              child: const Text('Close'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }
}