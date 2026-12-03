import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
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
    final email = _email.text.trim();
    if (_register && _name.text.trim().length < 2) {
      setState(() => _error = 'Indiquez votre nom.');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _error = 'Adresse e-mail invalide.');
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = 'Mot de passe trop court (6 caractères minimum).');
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
      if (mounted) setState(() => _error = AuthService.message(e.code));
    } catch (_) {
      if (mounted) setState(() => _error = 'Une erreur est survenue. Réessayez.');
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
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const Text(
                'Bienvenue sur QLESS',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink),
              ),
              const SizedBox(height: 4),
              Text(
                _register ? 'Créez votre compte citoyen.' : 'Prenez votre ticket sans vous déplacer.',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 28),
              if (_register) ...[
                const _Label('Nom'),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                ),
                const SizedBox(height: 16),
              ],
              const _Label('E-mail'),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 16),
              const _Label('Mot de passe'),
              TextField(
                controller: _password,
                obscureText: true,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(errorText: _error, errorMaxLines: 3),
              ),
              const SizedBox(height: 22),
              QButton(
                label: _register ? 'Créer mon compte' : 'Se connecter',
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: _loading ? null : _toggleMode,
                  child: Text(
                    _register ? 'Déjà un compte ? Se connecter' : 'Pas de compte ? Créer un compte',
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