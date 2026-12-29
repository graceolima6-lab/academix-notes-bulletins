import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.api,
    required this.onLogin,
    this.notice,
  });

  final ApiService api;
  final ValueChanged<AppUser> onLogin;
  final String? notice;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hidden = true;
  late String? _error = widget.notice;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Saisissez votre identifiant et votre mot de passe.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await widget.api.login(_email.text.trim(), _password.text);
      if (mounted) widget.onLogin(user);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _editServer() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ServerDialog(api: widget.api),
    );
    if (saved == true && mounted) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final form = Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: _buildForm(context),
                  ),
                ),
              );
              // Sur tablette ou en paysage, le panneau de présentation s'ajoute à gauche.
              if (constraints.maxWidth < 820) return form;
              return Row(
                children: [
                  const Expanded(child: _WelcomePanel()),
                  Expanded(child: form),
                ],
              );
            },
          ),
        ),
      );

  Widget _buildForm(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final texts = Theme.of(context).textTheme;
    return Card(
      color: Colors.white,
      elevation: 12,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: Color(0xFF0EA5E9),
              child: Icon(Icons.school_outlined, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              'ISIG-GOMA',
              textAlign: TextAlign.center,
              style: texts.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              'ESPACE ACADÉMIQUE',
              textAlign: TextAlign.center,
              style: texts.labelSmall?.copyWith(letterSpacing: 1.4),
            ),
            const SizedBox(height: 16),
            const Text('Connectez-vous à AcadémiX', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            TextField(
              controller: _email,
              enabled: !_loading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email ou matricule',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              enabled: !_loading,
              obscureText: _hidden,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _login(),
              decoration: InputDecoration(
                labelText: 'Mot de passe',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _hidden
                      ? 'Afficher le mot de passe'
                      : 'Masquer le mot de passe',
                  icon: Icon(
                    _hidden ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.error),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _loading ? null : _login,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(_loading ? 'Connexion…' : 'Se connecter'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loading ? null : _editServer,
              icon: const Icon(Icons.dns_outlined, size: 18),
              label: const Text('Adresse du serveur'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Présentation de l'application, affichée seulement sur grand écran.
class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel();

  static const _features = [
    ('Notes', Icons.grid_on_outlined),
    ('Bulletins', Icons.description_outlined),
    ('Statistiques', Icons.analytics_outlined),
  ];

  @override
  Widget build(BuildContext context) => Container(
        height: double.infinity,
        padding: const EdgeInsets.all(48),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.school_outlined, color: Colors.white, size: 54),
                const SizedBox(height: 16),
                const Text(
                  'Notes & bulletins',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'AcadémiX • Groupe 32',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final (label, icon) in _features)
                      Chip(avatar: Icon(icon), label: Text(label)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

/// Permet de changer l'adresse de l'API sans régénérer l'APK.
class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.api});

  final ApiService api;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final _url = TextEditingController(text: widget.api.baseUrl);

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormDialog(
        title: 'Adresse du serveur',
        onSubmit: () => widget.api.setBaseUrl(normalizeApiUrl(_url.text)!),
        fields: [
          AppTextField(
            controller: _url,
            label: 'Adresse',
            hint: 'http://192.168.1.20:3000',
            keyboardType: TextInputType.url,
            validator: (value) =>
                normalizeApiUrl(value) == null ? 'Adresse invalide' : null,
          ),
          const Text(
            'Le téléphone et l\'ordinateur qui héberge l\'API doivent être '
            'sur le même réseau Wi-Fi.',
          ),
        ],
      );
}
