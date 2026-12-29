import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import 'bulletin_view.dart';
import 'courses_view.dart';
import 'grades_view.dart';
import 'simulator_view.dart';
import 'stats_dashboard_view.dart';
import 'students_view.dart';
import 'teachers_view.dart';
import 'users_view.dart';

class _Section {
  const _Section(this.label, this.icon, this.build);

  final String label;
  final IconData icon;
  final Widget Function() build;
}

/// Accueil après connexion. Le menu dépend du rôle ; l'API revérifie toujours
/// les droits de son côté.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.api,
    required this.user,
    required this.onLogout,
  });

  final ApiService api;
  final AppUser user;
  final VoidCallback onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  late final List<_Section> _sections = _sectionsFor(widget.user);

  List<_Section> _sectionsFor(AppUser user) {
    final api = widget.api;
    final isAdmin = user.role == UserRole.admin;
    final dashboard = _Section(
      'Tableau de bord',
      Icons.insights,
      () => StatsDashboardView(api: api),
    );
    final students = _Section(
      'Étudiants',
      Icons.people_outline,
      () => StudentsView(api: api, canEdit: isAdmin),
    );
    final courses = _Section(
      'Cours',
      Icons.menu_book_outlined,
      () => CoursesView(api: api, canEdit: isAdmin),
    );
    final teachers = _Section(
      'Enseignants',
      Icons.badge_outlined,
      () => TeachersView(api: api),
    );
    final grades = _Section(
      'Saisie des notes',
      Icons.edit_note,
      () => GradesView(api: api),
    );
    final bulletins = _Section(
      isAdmin ? 'Bulletins' : 'Mon bulletin',
      Icons.description_outlined,
      () => BulletinView(api: api, user: user),
    );

    final users = _Section(
      'Utilisateurs',
      Icons.manage_accounts_outlined,
      () => UsersView(api: api),
    );
    final simulator = _Section(
      'Simulateur',
      Icons.calculate_outlined,
      () => SimulatorView(api: api),
    );

    return switch (user.role) {
      UserRole.admin => [
          dashboard,
          students,
          courses,
          teachers,
          grades,
          bulletins,
          users,
        ],
      UserRole.teacher => [dashboard, grades, students, courses],
      UserRole.student => [bulletins, courses, simulator],
    };
  }

  @override
  Widget build(BuildContext context) {
    final section = _sections[_index];
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(title: Text(section.label)),
      drawer: NavigationDrawer(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          Navigator.pop(context);
          setState(() => _index = index);
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AcadémiX', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(user.name),
                Text(
                  '${user.role.label} · ${user.email}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          for (final item in _sections)
            NavigationDrawerDestination(
              icon: Icon(item.icon),
              label: Text(item.label),
            ),
          const Divider(indent: 28, endIndent: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Se déconnecter'),
              onTap: widget.onLogout,
            ),
          ),
        ],
      ),
      body: SafeArea(
        // La clé force un nouvel écran, donc des données fraîches, à chaque changement.
        child: KeyedSubtree(key: ValueKey(_index), child: section.build()),
      ),
    );
  }
}
