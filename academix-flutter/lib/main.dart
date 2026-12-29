import 'package:flutter/material.dart';

import 'models/models.dart';
import 'services/api_service.dart';
import 'views/home_page.dart';
import 'views/login_page.dart';

void main() {
  runApp(AcademixApp(api: ApiService()));
}

/// Racine de l'application : affiche la connexion ou l'accueil selon la session.
class AcademixApp extends StatefulWidget {
  const AcademixApp({super.key, required this.api});

  final ApiService api;

  @override
  State<AcademixApp> createState() => _AcademixAppState();
}

class _AcademixAppState extends State<AcademixApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _starting = true;
  AppUser? _user;
  String? _notice;

  @override
  void initState() {
    super.initState();
    widget.api.onSessionExpired =
        () => _closeSession('Votre session a expiré. Reconnectez-vous.');
    _restore();
  }

  Future<void> _restore() async {
    final user = await widget.api.restoreSession();
    if (!mounted) return;
    setState(() {
      _starting = false;
      _user = user;
      _notice = null;
    });
  }

  void _closeSession([String? notice]) {
    if (!mounted) return;
    // Ferme les fenêtres encore ouvertes avant de revenir à la connexion.
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _user = null;
      _notice = notice;
    });
  }

  Future<void> _logout() async {
    await widget.api.logout();
    _closeSession();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return MaterialApp(
      title: 'AcadémiX',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
        inputDecorationTheme:
            const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: _starting
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : user == null
              ? LoginPage(
                  api: widget.api,
                  notice: _notice,
                  onLogin: (user) => setState(() {
                    _user = user;
                    _notice = null;
                  }),
                )
              : HomePage(api: widget.api, user: user, onLogout: _logout),
    );
  }
}
