import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../themes/app_theme.dart';
import '../widgets/app_text_field.dart';
import 'home_shell.dart';
import 'login_screen.dart';

// S-02: Reģistrācija
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _serverError;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool _validEmail(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    final confirm = _confirm.text;

    setState(() {
      _emailError = _validEmail(email) ? null : 'Ievadi derīgu e-pastu';
      _passwordError =
          password.length >= 8 ? null : 'Parolei jābūt vismaz 8 simboliem';
      _confirmError = confirm == password ? null : 'Paroles nesakrīt';
      _serverError = null;
    });
    if (_emailError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiClient.register(email, password, confirm);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeShell()),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _serverError = e.message;
        _loading = false;
      });
    }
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
              Text('Izveido kontu', style: text.headlineMedium),
              const SizedBox(height: AppSpacing.l),
              AppTextField(
                label: 'E-pasts',
                hint: 'vards@piemers.lv',
                controller: _email,
                errorText: _emailError,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: AppSpacing.m),
              AppTextField(
                label: 'Parole',
                hint: '••••••••',
                controller: _password,
                errorText: _passwordError,
                obscureText: true,
              ),
              const SizedBox(height: AppSpacing.m),
              AppTextField(
                label: 'Apstiprināt paroli',
                hint: '••••••••',
                controller: _confirm,
                errorText: _confirmError,
                obscureText: true,
              ),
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
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Izveidot kontu'),
              ),
              const SizedBox(height: AppSpacing.m),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Jau ir konts? Pieteikties',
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