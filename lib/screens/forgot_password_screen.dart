import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../themes/app_theme.dart';
import '../widgets/app_text_field.dart';

// S-04: Paroles atjaunošana (1. e-pasts, 2. kods + jaunā parole)
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _codeSent = false;
  bool _loading = false;

  String? _emailError;
  String? _codeError;
  String? _passwordError;
  String? _confirmError;
  String? _serverError;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // 1. solis: nosūta kodu uz e-pastu
  Future<void> _sendCode() async {
    final email = _email.text.trim();

    setState(() {
      _emailError = !email.contains('@') ? 'Ievadi derīgu e-pastu' : null;
      _serverError = null;
    });
    if (_emailError != null) return;

    setState(() => _loading = true);
    try {
      await ApiClient.requestPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _serverError = e.message;
        _loading = false;
      });
    }
  }

  // 2. solis: kods + jaunā parole
  Future<void> _resetPassword() async {
    final code = _code.text.trim();
    final password = _password.text;
    final confirm = _confirm.text;

    setState(() {
      _codeError = code.isEmpty ? 'Ievadi kodu no e-pasta' : null;
      _passwordError =
          password.length < 8 ? 'Parolei jābūt vismaz 8 simbolus garai' : null;
      _confirmError = confirm != password ? 'Paroles nesakrīt' : null;
      _serverError = null;
    });
    if (_codeError != null || _passwordError != null || _confirmError != null) {
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiClient.resetPassword(
        _email.text.trim(),
        code,
        password,
        confirm,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Parole nomainīta. Piesakies ar jauno paroli.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _serverError = e.message;
        _loading = false;
      });
    }
  }

  Widget _loadingOr(String label) {
    if (!_loading) return Text(label);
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
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Paroles atjaunošana', style: text.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _codeSent
                    ? 'Ja šāds konts pastāv, kods ir nosūtīts uz e-pastu. '
                        'Kods ir derīgs 30 minūtes.'
                    : 'Nosūtīsim paroles atjaunošanas kodu uz tavu e-pastu.',
                style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.l),
              AppTextField(
                label: 'E-pasts',
                hint: 'vards@piemers.lv',
                controller: _email,
                errorText: _emailError,
                keyboardType: TextInputType.emailAddress,
              ),
              if (_codeSent) ...[
                const SizedBox(height: AppSpacing.m),
                AppTextField(
                  label: 'Kods no e-pasta',
                  hint: '123456',
                  controller: _code,
                  errorText: _codeError,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.m),
                AppTextField(
                  label: 'Jaunā parole',
                  hint: '••••••••',
                  controller: _password,
                  errorText: _passwordError,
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
              ],
              if (_serverError != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.m),
                  child: Text(
                    _serverError!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              const SizedBox(height: AppSpacing.l),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : (_codeSent ? _resetPassword : _sendCode),
                child: _loadingOr(_codeSent ? 'Mainīt paroli' : 'Sūtīt kodu'),
              ),
              if (_codeSent)
                Center(
                  child: TextButton(
                    onPressed: _loading ? null : _sendCode,
                    child: const Text(
                      'Nosūtīt kodu vēlreiz',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}