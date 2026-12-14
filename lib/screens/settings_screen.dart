import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../themes/app_theme.dart';
import 'welcome_screen.dart';
import 'profile_screen.dart';
import 'suggestions_screen.dart';

// S-12: Konta iestatījumi
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }


  // Pāriet uz sākumekrānu un aizmirst iepriekšējos ekrānus
  void _goToWelcome(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // Izrakstās un atgriežas uz sākumekrānu
  Future<void> _logout(BuildContext context) async {
    await ApiClient.logout();
    if (!context.mounted) return;
    _goToWelcome(context);
  }

  // VDAR: lejupielādēt savus datus
  Future<void> _exportData(BuildContext context) async {
    try {
      final json = await ApiClient.exportData();
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Mani dati'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(json),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: json));
                if (dialogContext.mounted) {
                  _message(dialogContext, 'Dati nokopēti');
                }
              },
              child: const Text('Kopēt'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Aizvērt'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.unauthorized) {
        await ApiClient.logout();
        if (!context.mounted) return;
        _goToWelcome(context);
        return;
      }
      _message(context, e.message);
    }
  }

  // VDAR: dzēst kontu (ar apstiprinājumu)
  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dzēst kontu?'),
        content: const Text(
          'Tiks neatgriezeniski dzēsts tavs konts un visi abonementi. '
          'Šo darbību nevar atsaukt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Atcelt'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Dzēst',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ApiClient.deleteAccount();
      if (!context.mounted) return;
      _goToWelcome(context);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.unauthorized) {
        await ApiClient.logout();
        if (!context.mounted) return;
        _goToWelcome(context);
        return;
      }
      _message(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.l),
          children: [
            Text('Konta iestatījumi', style: text.headlineMedium),
            const SizedBox(height: AppSpacing.m),
                        _SettingsRow(
              label: 'Mans profils',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              ),
            ),
                        _SettingsRow(
              label: 'E-pasta ieteikumi',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SuggestionsScreen(),
                ),
              ),
            ),
            _SettingsRow(
              label: 'Lejupielādēt manus datus',
              onTap: () => _exportData(context),
            ),
            _SettingsRow(
              label: 'Dzēst kontu',
              color: AppColors.error,
              onTap: () => _deleteAccount(context),
            ),
            _SettingsRow(
              label: 'Iziet',
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}

// Viena iestatījumu rinda ar bultiņu
class _SettingsRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _SettingsRow({
    required this.label,
    required this.onTap,
    this.color = AppColors.textMain,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: color),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: color == AppColors.textMain
                  ? AppColors.textSecondary
                  : color,
            ),
          ],
        ),
      ),
    );
  }
}