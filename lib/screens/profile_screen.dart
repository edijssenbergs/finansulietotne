import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../themes/app_theme.dart';
import '../widgets/app_text_field.dart';
import 'welcome_screen.dart';

// Mans profils: e-pasta un paroles maiņa
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _email = TextEditingController();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  bool _loadingProfile = true;
  String? _loadError;
  bool _savingEmail = false;
  bool _savingPassword = false;

  String? _emailError;
  String? _currentError;
  String? _newError;
  String? _confirmError;
  String? _passwordMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _email.dispose();
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // Sesija beigusies: izrakstām un atgriežamies sākumā
  Future<void> _goToWelcome() async {
    await ApiClient.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loadingProfile = true;
      _loadError = null;
    });
    try {
      final email = await ApiClient.fetchEmail();
      if (!mounted) return;
      setState(() {
        _email.text = email;
        _loadingProfile = false;
      });
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _goToWelcome();
        return;
      }
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _loadingProfile = false;
      });
    }
  }

  Future<void> _saveEmail() async {
    final email = _email.text.trim();
    setState(() {
      _emailError = !email.contains('@') ? 'Ievadi derīgu e-pastu' : null;
    });
    if (_emailError != null) return;

    setState(() => _savingEmail = true);
    try {
      await ApiClient.updateEmail(email);
      if (!mounted) return;
      setState(() => _savingEmail = false);
      _message('E-pasts nomainīts');
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _goToWelcome();
        return;
      }
      if (!mounted) return;
      setState(() {
        _emailError = e.message;
        _savingEmail = false;
      });
    }
  }

  Future<void> _changePassword() async {
    final current = _current.text;
    final password = _new.text;
    final confirm = _confirm.text;

    setState(() {
      _currentError = current.isEmpty ? 'Ievadi esošo paroli' : null;
      _newError =
          password.length < 8 ? 'Parolei jābūt vismaz 8 simbolus garai' : null;
      _confirmError = confirm != password ? 'Paroles nesakrīt' : null;
      _passwordMessage = null;
    });
    if (_currentError != null || _newError != null || _confirmError != null) {
      return;
    }

    setState(() => _savingPassword = true);
    try {
      await ApiClient.changePassword(current, password, confirm);
      if (!mounted) return;
      _current.clear();
      _new.clear();
      _confirm.clear();
      setState(() => _savingPassword = false);
      _message('Parole nomainīta');
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _goToWelcome();
        return;
      }
      if (!mounted) return;
      setState(() {
        _passwordMessage = e.message;
        _savingPassword = false;
      });
    }
  }

  Widget _buttonLabel(String label, bool saving) {
    if (!saving) return Text(label);
    return const SizedBox(
      height: 20,
      width: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: SafeArea(
        child: _loadingProfile
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.l),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _loadError!,
                            style: const TextStyle(color: AppColors.error),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.m),
                          ElevatedButton(
                            onPressed: _loadProfile,
                            child: const Text('Mēģināt vēlreiz'),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.l),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mans profils', style: text.headlineMedium),
                        const SizedBox(height: AppSpacing.l),
                        Text('E-pasts', style: text.titleMedium),
                        const SizedBox(height: AppSpacing.s),
                        AppTextField(
                          label: 'E-pasts',
                          hint: 'vards@piemers.lv',
                          controller: _email,
                          errorText: _emailError,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        ElevatedButton(
                          onPressed: _savingEmail ? null : _saveEmail,
                          child: _buttonLabel('Saglabāt e-pastu', _savingEmail),
                        ),
                        const SizedBox(height: AppSpacing.l),
                        Text('Paroles maiņa', style: text.titleMedium),
                        const SizedBox(height: AppSpacing.s),
                        AppTextField(
                          label: 'Esošā parole',
                          hint: '••••••••',
                          controller: _current,
                          errorText: _currentError,
                          obscureText: true,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        AppTextField(
                          label: 'Jaunā parole',
                          hint: '••••••••',
                          controller: _new,
                          errorText: _newError,
                          obscureText: true,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        AppTextField(
                          label: 'Atkārto jauno paroli',
                          hint: '••••••••',
                          controller: _confirm,
                          errorText: _confirmError,
                          obscureText: true,
                        ),
                        if (_passwordMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.m),
                            child: Text(
                              _passwordMessage!,
                              style: const TextStyle(color: AppColors.error),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.m),
                        ElevatedButton(
                          onPressed: _savingPassword ? null : _changePassword,
                          child: _buttonLabel('Mainīt paroli', _savingPassword),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}