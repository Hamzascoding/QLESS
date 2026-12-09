import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
import '../core/widgets/q_button.dart';
import '../services/auth_service.dart';

/// Écran de connexion et d'inscription du citoyen.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _register = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppText.of(context);
    final email = _email.text.trim();
    if (_register && _name.text.trim().length < 2) {
      setState(() => _error = t.errName);
      return;
    }
    if (!email.contains('@')) {
      setState(() => _error = t.errEmail);
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = t.errPasswordShort);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_register) {
        await _auth.register(name: _name.text, email: email, password: _password.text);
      } else {
        await _auth.signIn(email, _password.text);
      }
      // Rien d'autre à faire : AuthGate détecte la connexion et change d'écran.
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = t.authMessage(e.code));
    } catch (_) {
      if (mounted) setState(() => _error = t.errGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _register = !_register;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final langue = AppSettings.locale.value.languageCode;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                // Choix de la langue avant la connexion (ensuite : onglet Profil).
                child: PopupMenuButton<String>(
                  initialValue: langue,
                  onSelected: (code) => AppSettings.locale.value = Locale(code),
                  itemBuilder: (_) => [
                    for (final MapEntry(key: code, value: name) in AppSettings.languageNames.entries)
                      PopupMenuItem(value: code, child: Text(name)),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.language, size: 18, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Text(AppSettings.languageNames[langue] ?? langue,
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.confirmation_number_outlined, color: Colors.white),
              ),
              const SizedBox(height: 20),
              Text(
                t.welcome,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
              const SizedBox(height: 4),
              Text(
                _register ? t.registerSubtitle : t.loginSubtitle,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 28),
              if (_register) ...[
                _Label(t.nameLabel),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                ),
                const SizedBox(height: 16),
              ],
              _Label(t.emailLabel),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 16),
              _Label(t.passwordLabel),
              TextField(
                controller: _password,
                obscureText: true,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(errorText: _error, errorMaxLines: 3),
              ),
              const SizedBox(height: 22),
              QButton(
                label: _register ? t.createAccount : t.signIn,
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: _loading ? null : _toggleMode,
                  child: Text(
                    _register ? t.haveAccount : t.noAccount,
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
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

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}