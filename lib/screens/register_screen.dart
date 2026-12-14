import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/app_fields.dart';
import '../widgets/auth_layout.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthService();
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_nom, _prenom, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _auth.register(
        nom: _nom.text,
        prenom: _prenom.text,
        email: _email.text,
        password: _password.text,
      );
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) showMessage(context, AuthService.message(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Créer un compte',
      subtitle: 'Rejoignez la communauté qui retrouve les objets.',
      icon: Icons.person_add_alt_1_rounded,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppField(
              controller: _prenom,
              label: 'Prénom',
              icon: Icons.person_outline_rounded,
            ),
            AppField(
              controller: _nom,
              label: 'Nom',
              icon: Icons.badge_outlined,
            ),
            AppField(
              controller: _email,
              label: 'E-mail',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: emailValidator,
            ),
            PasswordField(
              controller: _password,
              validator: (v) =>
                  (v?.length ?? 0) < 6 ? '6 caractères minimum' : null,
            ),
            PasswordField(
              controller: _confirm,
              label: 'Confirmer le mot de passe',
              validator: (v) => v != _password.text
                  ? 'Les mots de passe sont différents'
                  : requiredField(v),
            ),
            const SizedBox(height: 8),
            LoadingButton(
              label: 'S\'inscrire',
              loading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: const Text('Déjà inscrit ? Se connecter'),
            ),
          ],
        ),
      ),
    );
  }
}
