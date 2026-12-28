import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'bulletin_pdf_service.dart';

class AcademixShell extends StatefulWidget {
  final Map<String, dynamic> user;
  final Widget? adminContent;

  const AcademixShell({super.key, required this.user, this.adminContent});

  @override
  State<AcademixShell> createState() => _AcademixShellState();
}

class _AcademixShellState extends State<AcademixShell> {
  static const slate950 = Color(0xFF0F172A);
  static const slate800 = Color(0xFF1E293B);

  int _selected = 0;
  bool _dark = true;
  bool _loading = true;
  String? _error;
  List<dynamic> _students = [];
  List<dynamic> _courses = [];
  List<dynamic> _grades = [];
  Map<String, dynamic>? _bulletin;

  String get apiBase =>
      kIsWeb ? 'http://localhost:3000/api' : 'http://$_androidHost:3000/api';
  String get _androidHost => '172.20.10.5';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final courses = await http.get(Uri.parse('$apiBase/courses'));
      final grades = await http.get(Uri.parse('$apiBase/grades'));
      final students = await http.get(Uri.parse('$apiBase/students'));
      if (courses.statusCode == 200) {
        _courses = jsonDecode(courses.body) as List<dynamic>;
      }
      if (grades.statusCode == 200) {
        _grades = jsonDecode(grades.body) as List<dynamic>;
      }
      if (students.statusCode == 200) {
        _students = jsonDecode(students.body) as List<dynamic>;
      }

      if (_role == 'student') {
        dynamic match;
        for (final item in _students) {
          final student = item as Map;
          final email = '${student['email'] ?? ''}'.toLowerCase();
          final name = '${student['full_name'] ?? ''}'.toLowerCase();
          if (email == '${widget.user['email'] ?? ''}'.toLowerCase() ||
              name == '${widget.user['name'] ?? ''}'.toLowerCase()) {
            match = student;
            break;
          }
        }
        if (match != null) {
          final response = await http.get(
            Uri.parse('$apiBase/bulletins/${match['id']}'),
          );
          if (response.statusCode == 200) {
            _bulletin = Map<String, dynamic>.from(
              jsonDecode(response.body) as Map,
            );
          }
        }
      }
    } catch (e) {
      _error = '$e';
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  String get _role => '${widget.user['role'] ?? 'student'}'.toLowerCase();

  List<_NavItem> get _items {
    if (_role == 'admin') {
      return const [
        _NavItem('Tableau de bord', Icons.dashboard_outlined),
        _NavItem('Étudiants', Icons.people_outline),
        _NavItem('Enseignants', Icons.school_outlined),
        _NavItem('Cours', Icons.menu_book_outlined),
        _NavItem('Notes', Icons.grid_on_outlined),
        _NavItem('Bulletins', Icons.article_outlined),
        _NavItem('Utilisateurs', Icons.manage_accounts_outlined),
      ];
    }
    if (_role == 'teacher') {
      return const [
        _NavItem('Tableau de bord', Icons.dashboard_outlined),
        _NavItem('Mes cours', Icons.menu_book_outlined),
        _NavItem('Saisie des notes', Icons.grid_on_outlined),
        _NavItem('Bulletins', Icons.article_outlined),
        _NavItem('Messagerie', Icons.mail_outline),
      ];
    }
    return const [
      _NavItem('Tableau de bord', Icons.dashboard_outlined),
      _NavItem('Mes données', Icons.folder_outlined),
      _NavItem('Mon profil', Icons.person_outline),
      _NavItem('Messagerie', Icons.mail_outline),
      _NavItem('Grille de cotes', Icons.grid_on_outlined),
      _NavItem('Mes travaux', Icons.science_outlined),
      _NavItem('Simulateur', Icons.calculate_outlined),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final sidebar = _Sidebar(
      role: _role,
      items: _items,
      selected: _selected,
      onSelected: (index) => setState(() => _selected = index),
      dark: _dark,
    );
    final content = _buildContent();

    if (width >= 900) {
      return Scaffold(
        backgroundColor: _dark
            ? const Color(0xFF111827)
            : const Color(0xFFF1F5F9),
        body: Row(
          children: [
            SizedBox(width: 252, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  _TopBar(
                    user: widget.user,
                    dark: _dark,
                    onTheme: () => setState(() => _dark = !_dark),
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      drawer: Drawer(width: 280, backgroundColor: slate950, child: sidebar),
      backgroundColor: _dark
          ? const Color(0xFF111827)
          : const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _dark ? slate800 : Colors.white,
        foregroundColor: _dark ? Colors.white : slate950,
        title: Text(_items[_selected.clamp(0, _items.length - 1)].label),
        actions: [
          IconButton(
            tooltip: 'Changer le thème',
            onPressed: () => setState(() => _dark = !_dark),
            icon: Icon(
              _dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: content,
    );
  }

  Widget _buildContent() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.red)),
      );
    }
    if (_role == 'admin' && widget.adminContent != null) {
      if (_selected == 0) {
        return _Dashboard(
          role: _role,
          students: _students,
          courses: _courses,
          grades: _grades,
        );
      }
      return widget.adminContent!;
    }
    if (_selected == 0) {
      return _Dashboard(
        role: _role,
        students: _students,
        courses: _courses,
        grades: _grades,
      );
    }
    if (_role == 'student') {
      if (_selected == 2) return _ProfileCard(user: widget.user);
      if (_selected == 3) return const _MessagesView();
      if (_selected == 4) return _StudentGrades(bulletin: _bulletin);
      if (_selected == 5) return const _TpTree();
      if (_selected == 6) return const _AverageSimulator();
      if (_selected == 1) {
        return _SimpleTable(title: 'Mes données', rows: _courses);
      }
    }
    if (_role == 'teacher') {
      if (_selected == 1) {
        return _SimpleTable(title: 'Mes cours', rows: _courses);
      }
      if (_selected == 2) return _GradesTable(grades: _grades);
    }
    return _SimpleTable(title: _items[_selected].label, rows: _courses);
  }
}

class _NavItem {
  final String label;
  final IconData icon;

  const _NavItem(this.label, this.icon);
}

class _Sidebar extends StatelessWidget {
  final String role;
  final List<_NavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool dark;

  const _Sidebar({
    required this.role,
    required this.items,
    required this.selected,
    required this.onSelected,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F172A),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 18, 18, 28),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: Colors.white),
                  SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ISIG-GOMA',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'ESPACE ACADÉMIQUE',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 21,
                    backgroundColor: Color(0xFF38BDF8),
                    child: Icon(Icons.school, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          role == 'student'
                              ? 'ESPACE ÉTUDIANT'
                              : role == 'teacher'
                              ? 'ESPACE ENSEIGNANT'
                              : 'ESPACE ADMIN',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Academix',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, index) {
                  final active = selected == index;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      selected: active,
                      selectedTileColor: const Color(0xFF1E293B),
                      leading: Icon(
                        items[index].icon,
                        color: active
                            ? const Color(0xFF60A5FA)
                            : const Color(0xFFCBD5E1),
                      ),
                      title: Text(
                        items[index].label,
                        style: TextStyle(
                          color: active
                              ? Colors.white
                              : const Color(0xFFCBD5E1),
                          fontSize: 13,
                        ),
                      ),
                      onTap: () => onSelected(index),
                    ),
                  );
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: ListTile(
                leading: Icon(Icons.logout, color: Color(0xFFF87171)),
                title: Text(
                  'Déconnexion',
                  style: TextStyle(color: Color(0xFFF87171)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool dark;
  final VoidCallback onTheme;

  const _TopBar({
    required this.user,
    required this.dark,
    required this.onTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: dark ? const Color(0xFF1E293B) : Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: dark
                      ? const Color(0xFF475569)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'Rechercher...',
                style: TextStyle(
                  color: dark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: onTheme,
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(child: Text('${user['name'] ?? 'U'}'.substring(0, 1))),
          const SizedBox(width: 8),
          Text(
            '${user['name'] ?? ''}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: dark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  final String role;
  final List<dynamic> students;
  final List<dynamic> courses;
  final List<dynamic> grades;

  const _Dashboard({
    required this.role,
    required this.students,
    required this.courses,
    required this.grades,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 112,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(24),
            child: const Row(
              children: [
                Icon(Icons.science_outlined, color: Colors.white, size: 36),
                SizedBox(width: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Portail académique',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Année académique 2026-2027',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _KpiCard(
                'Étudiants',
                '${students.length}',
                Icons.people_outline,
                const Color(0xFF2563EB),
              ),
              _KpiCard(
                'Cours',
                '${courses.length}',
                Icons.menu_book_outlined,
                const Color(0xFF10B981),
              ),
              _KpiCard(
                'Notes',
                '${grades.length}',
                Icons.grid_on_outlined,
                const Color(0xFFF59E0B),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 104,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimpleTable extends StatelessWidget {
  final String title;
  final List<dynamic> rows;

  const _SimpleTable({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: rows.map((item) {
                final row = item as Map;
                return Card(
                  child: ListTile(
                    title: Text(
                      '${row['title'] ?? row['full_name'] ?? row['name'] ?? ''}',
                    ),
                    subtitle: Text(
                      '${row['code'] ?? row['matricule'] ?? row['email'] ?? ''}',
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradesTable extends StatelessWidget {
  final List<dynamic> grades;

  const _GradesTable({required this.grades});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saisie des notes',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: grades.map((item) {
                final row = item as Map;
                return Card(
                  child: ListTile(
                    title: Text('${row['student_name'] ?? ''}'),
                    subtitle: Text(
                      '${row['code'] ?? ''} • CC ${row['cc_score']} • Examen ${row['exam_score']}',
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentGrades extends StatelessWidget {
  final Map<String, dynamic>? bulletin;

  const _StudentGrades({required this.bulletin});

  @override
  Widget build(BuildContext context) {
    final courses = bulletin?['courses'] as List<dynamic>? ?? [];
    final summary = Map<String, dynamic>.from(
      bulletin?['summary'] as Map? ?? {},
    );
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grille de cotes',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: bulletin == null
                ? null
                : () {
                    final student = Map<String, dynamic>.from(
                      bulletin!['student'] as Map,
                    );
                    BulletinPdfService.exportBulletinPdf(
                      studentName: '${student['full_name'] ?? ''}',
                      matricule: '${student['matricule'] ?? ''}',
                      promotion: '${student['promotion'] ?? ''}',
                      grades: courses,
                      generalAverage: (summary['general_average'] as num? ?? 0)
                          .toDouble(),
                    );
                  },
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Exporter/Imprimer PDF'),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: courses.map((item) {
                final course = item as Map;
                return Card(
                  child: ListTile(
                    title: Text('${course['title'] ?? ''}'),
                    subtitle: Text(
                      '${course['code'] ?? ''} • CC ${course['cc_score'] ?? '-'} • Examen ${course['exam_score'] ?? '-'}',
                    ),
                    trailing: Text('${course['course_average'] ?? '-'}'),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final Map<String, dynamic> user;

  const _ProfileCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final name = '${user['name'] ?? 'Utilisateur'}';
    final email = '${user['email'] ?? ''}';
    final role = '${user['role'] ?? ''}';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: Color(0xB3FFFFFF),
                  child: Icon(Icons.person, size: 42, color: Colors.white),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        email,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      Text(role, style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Informations personnelles',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _ProfileField(label: 'Nom', value: name),
                  _ProfileField(label: 'E-mail', value: email),
                  _ProfileField(label: 'Rôle', value: role),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        readOnly: true,
        controller: TextEditingController(text: value),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class _MessagesView extends StatelessWidget {
  const _MessagesView();

  @override
  Widget build(BuildContext context) {
    final services = const [
      ('Académique', Icons.account_balance),
      ('Secrétariat', Icons.folder_shared_outlined),
      ('Section', Icons.groups_outlined),
      ('Département', Icons.apartment_outlined),
      ('Apparitorat', Icons.badge_outlined),
    ];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Messages', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 280,
                  child: Card(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: services
                          .map(
                            (service) => ListTile(
                              leading: Icon(
                                service.$2,
                                color: const Color(0xFF38BDF8),
                              ),
                              title: Text(service.$1),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          const Expanded(
                            child: Center(
                              child: Text(
                                'Aucun échange. Écrivez votre premier message ci-dessous.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          TextField(
                            decoration: const InputDecoration(
                              hintText: 'Objet (facultatif)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText: 'Votre message...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: null,
                              icon: const Icon(Icons.send),
                              label: const Text('Envoyer'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TpTree extends StatelessWidget {
  const _TpTree();

  @override
  Widget build(BuildContext context) {
    final years = const [
      ('2026-2027', 6),
      ('2025-2026', 16),
      ('2024-2025', 14),
    ];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mes travaux pratiques',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Card(
              child: ListView(
                children: [
                  for (final year in years)
                    ExpansionTile(
                      leading: const Icon(Icons.folder_outlined),
                      title: Text('${year.$1} (${year.$2})'),
                      children: const [
                        ListTile(
                          leading: Icon(Icons.description_outlined),
                          title: Text('TP en attente'),
                        ),
                        ListTile(
                          leading: Icon(Icons.description_outlined),
                          title: Text('TP corrigé'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AverageSimulator extends StatefulWidget {
  const _AverageSimulator();

  @override
  State<_AverageSimulator> createState() => _AverageSimulatorState();
}

class _AverageSimulatorState extends State<_AverageSimulator> {
  final cc = TextEditingController(text: '10');
  final exam = TextEditingController(text: '10');
  double ccWeight = 0.4;
  double examWeight = 0.6;

  double get average =>
      (double.tryParse(cc.text) ?? 0) * ccWeight +
      (double.tryParse(exam.text) ?? 0) * examWeight;

  @override
  void dispose() {
    cc.dispose();
    exam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Simulateur de moyenne',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: cc,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Note CC (/20)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: exam,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Note Examen (/20)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),
              Text(
                'Moyenne pondérée (${(ccWeight * 100).round()}% CC / ${(examWeight * 100).round()}% Examen)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                average.toStringAsFixed(2),
                style: const TextStyle(
                  fontSize: 34,
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
