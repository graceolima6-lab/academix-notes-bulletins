import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const AcademixApp());
}

class AcademixApp extends StatelessWidget {
  const AcademixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AcadémiX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String baseUrl = 'http://localhost:3000/api';

  int _selectedIndex = 0;

  String _healthStatus = 'Vérification de la connexion...';
  bool _isConnected = false;

  bool _loadingStudents = false;
  List<dynamic> _students = [];

  bool _loadingCourses = false;
  List<dynamic> _courses = [];

  @override
  void initState() {
    super.initState();
    _checkHealthAndLoadData();
  }

  Future<void> _checkHealthAndLoadData() async {
    try {
      final healthRes = await http.get(Uri.parse('$baseUrl/health'));
      if (!mounted) return;
      if (healthRes.statusCode == 200) {
        final decoded = jsonDecode(healthRes.body);
        final msg = (decoded is Map && decoded['message'] != null)
            ? decoded['message'].toString()
            : 'Connecté à l\'API';
        setState(() {
          _isConnected = true;
          _healthStatus = msg;
        });
        await Future.wait([
          _fetchStudents(),
          _fetchCourses(),
        ]);
      } else {
        setState(() {
          _isConnected = false;
          _healthStatus = 'Erreur API (${healthRes.statusCode})';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isConnected = false;
        _healthStatus = 'API inaccessible : $e';
      });
    }
  }

  List<dynamic> _decodeList(String body) {
    final decoded = jsonDecode(body);
    if (decoded is List) {
      final list = List<dynamic>.from(decoded);
      list.sort((a, b) {
        final idA = int.tryParse('${(a is Map ? a['id'] : 0) ?? 0}') ?? 0;
        final idB = int.tryParse('${(b is Map ? b['id'] : 0) ?? 0}') ?? 0;
        return idA.compareTo(idB);
      });
      return list;
    }
    return [];
  }

  String _studentName(Map s) =>
      '${s['full_name'] ?? s['name'] ?? 'Sans nom'}';

  Future<void> _fetchStudents() async {
    if (!mounted) return;
    setState(() => _loadingStudents = true);
    try {
      final res = await http.get(Uri.parse('$baseUrl/students'));
      if (!mounted) return;
      if (res.statusCode == 200) {
        setState(() {
          _students = _decodeList(res.body);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur chargement étudiants : $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingStudents = false);
      }
    }
  }

  Future<void> _fetchCourses() async {
    if (!mounted) return;
    setState(() => _loadingCourses = true);
    try {
      final res = await http.get(Uri.parse('$baseUrl/courses'));
      if (!mounted) return;
      if (res.statusCode == 200) {
        setState(() {
          _courses = _decodeList(res.body);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur cours (${res.statusCode}) : ${res.body}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur chargement cours : $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingCourses = false);
      }
    }
  }

  Future<void> _addStudentDialog() async {
    final matriculeCtrl = TextEditingController();
    final fullNameCtrl = TextEditingController();
    final promotionCtrl = TextEditingController(text: 'L3 Informatique');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter un étudiant'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: matriculeCtrl,
              decoration: const InputDecoration(labelText: 'Matricule'),
            ),
            TextField(
              controller: fullNameCtrl,
              decoration: const InputDecoration(labelText: 'Nom complet'),
            ),
            TextField(
              controller: promotionCtrl,
              decoration: const InputDecoration(labelText: 'Promotion'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved == true &&
        matriculeCtrl.text.trim().isNotEmpty &&
        fullNameCtrl.text.trim().isNotEmpty) {
      final promotionValue = promotionCtrl.text.trim().isEmpty
          ? 'L3 Informatique'
          : promotionCtrl.text.trim();

      final res = await http.post(
        Uri.parse('$baseUrl/students'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'matricule': matriculeCtrl.text.trim(),
          'full_name': fullNameCtrl.text.trim(),
          'promotion': promotionValue,
        }),
      );

      if (res.statusCode == 201 || res.statusCode == 200) {
        await _fetchStudents();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec ajout (${res.statusCode}) : ${res.body}')),
        );
      }
    }
  }

  Future<void> _viewStudentDialog(Map student) async {
    final name = _studentName(student);
    final matricule = student['matricule'] ?? '-';
    final promotion = student['promotion'] ?? '-';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID : ${student['id'] ?? '-'}'),
            const SizedBox(height: 6),
            Text('Matricule : $matricule'),
            const SizedBox(height: 6),
            Text('Nom complet : $name'),
            const SizedBox(height: 6),
            Text('Promotion : $promotion'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _editStudentDialog(Map student) async {
    final id = student['id'];
    if (id == null) return;

    final matriculeCtrl = TextEditingController(text: '${student['matricule'] ?? ''}');
    final fullNameCtrl = TextEditingController(text: _studentName(student));
    final promotionCtrl = TextEditingController(
      text: '${student['promotion'] ?? 'L3 Informatique'}',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier l\'étudiant'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: matriculeCtrl,
              decoration: const InputDecoration(labelText: 'Matricule'),
            ),
            TextField(
              controller: fullNameCtrl,
              decoration: const InputDecoration(labelText: 'Nom complet'),
            ),
            TextField(
              controller: promotionCtrl,
              decoration: const InputDecoration(labelText: 'Promotion'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved == true &&
        matriculeCtrl.text.trim().isNotEmpty &&
        fullNameCtrl.text.trim().isNotEmpty) {
      final promotionValue = promotionCtrl.text.trim().isEmpty
          ? 'L3 Informatique'
          : promotionCtrl.text.trim();

      final res = await http.put(
        Uri.parse('$baseUrl/students/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'matricule': matriculeCtrl.text.trim(),
          'full_name': fullNameCtrl.text.trim(),
          'promotion': promotionValue,
        }),
      );

      if (res.statusCode == 200) {
        await _fetchStudents();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Étudiant modifié avec succès.')),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec modification (${res.statusCode}) : ${res.body}')),
        );
      }
    }
  }

  Future<void> _deleteStudent(Map student) async {
    final id = student['id'];
    if (id == null) return;
    final name = _studentName(student);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'étudiant'),
        content: Text('Voulez-vous vraiment supprimer « $name » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final res = await http.delete(Uri.parse('$baseUrl/students/$id'));
      if (res.statusCode == 200) {
        await _fetchStudents();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Étudiant supprimé.')),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec suppression (${res.statusCode}) : ${res.body}')),
        );
      }
    }
  }

  Future<void> _addCourseDialog() async {
    final codeCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final promotionCtrl = TextEditingController(text: 'L3 Informatique');
    final creditsCtrl = TextEditingController(text: '3');
    final teacherCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter un cours'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Code du cours (ex: INF-306)'),
              ),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Intitulé du cours'),
              ),
              TextField(
                controller: promotionCtrl,
                decoration: const InputDecoration(labelText: 'Promotion'),
              ),
              TextField(
                controller: creditsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Crédits / Pondération'),
              ),
              TextField(
                controller: teacherCtrl,
                decoration: const InputDecoration(labelText: 'Enseignant (optionnel)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved == true &&
        codeCtrl.text.trim().isNotEmpty &&
        titleCtrl.text.trim().isNotEmpty) {
      final creditsValue = int.tryParse(creditsCtrl.text.trim()) ?? 3;
      final promotionValue = promotionCtrl.text.trim().isEmpty
          ? 'L3 Informatique'
          : promotionCtrl.text.trim();
      final teacherValue =
          teacherCtrl.text.trim().isEmpty ? null : teacherCtrl.text.trim();

      final res = await http.post(
        Uri.parse('$baseUrl/courses'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code': codeCtrl.text.trim(),
          'title': titleCtrl.text.trim(),
          'promotion': promotionValue,
          'credits': creditsValue,
          'teacher_name': teacherValue,
        }),
      );

      if (res.statusCode == 201 || res.statusCode == 200) {
        await _fetchCourses();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cours ajouté avec succès.')),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec ajout cours (${res.statusCode}) : ${res.body}')),
        );
      }
    }
  }

  Future<void> _viewCourseDialog(Map course) async {
    final title = course['title'] ?? course['name'] ?? 'Cours sans titre';
    final code = course['code'] ?? '-';
    final promotion = course['promotion'] ?? 'L3 Informatique';
    final credits = course['credits'] ?? course['ponderation'] ?? '-';
    final teacher = course['teacher_name'] ?? 'Non assigné';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$title'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID : ${course['id'] ?? '-'}'),
            const SizedBox(height: 6),
            Text('Code : $code'),
            const SizedBox(height: 6),
            Text('Promotion : $promotion'),
            const SizedBox(height: 6),
            Text('Crédits / Pondération : $credits'),
            const SizedBox(height: 6),
            Text('Enseignant : $teacher'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _editCourseDialog(Map course) async {
    final id = course['id'];
    if (id == null) return;

    final codeCtrl = TextEditingController(text: '${course['code'] ?? ''}');
    final titleCtrl = TextEditingController(
      text: '${course['title'] ?? course['name'] ?? ''}',
    );
    final promotionCtrl = TextEditingController(
      text: '${course['promotion'] ?? 'L3 Informatique'}',
    );
    final creditsCtrl = TextEditingController(
      text: '${course['credits'] ?? course['ponderation'] ?? 3}',
    );
    final teacherCtrl = TextEditingController(
      text: '${course['teacher_name'] ?? ''}',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier le cours'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Code du cours'),
              ),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Intitulé du cours'),
              ),
              TextField(
                controller: promotionCtrl,
                decoration: const InputDecoration(labelText: 'Promotion'),
              ),
              TextField(
                controller: creditsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Crédits / Pondération'),
              ),
              TextField(
                controller: teacherCtrl,
                decoration: const InputDecoration(labelText: 'Enseignant'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved == true &&
        codeCtrl.text.trim().isNotEmpty &&
        titleCtrl.text.trim().isNotEmpty) {
      final creditsValue = int.tryParse(creditsCtrl.text.trim()) ?? 3;
      final promotionValue = promotionCtrl.text.trim().isEmpty
          ? 'L3 Informatique'
          : promotionCtrl.text.trim();
      final teacherValue =
          teacherCtrl.text.trim().isEmpty ? null : teacherCtrl.text.trim();

      final res = await http.put(
        Uri.parse('$baseUrl/courses/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code': codeCtrl.text.trim(),
          'title': titleCtrl.text.trim(),
          'promotion': promotionValue,
          'credits': creditsValue,
          'teacher_name': teacherValue,
        }),
      );

      if (res.statusCode == 200) {
        await _fetchCourses();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cours modifié avec succès.')),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec modification (${res.statusCode}) : ${res.body}')),
        );
      }
    }
  }

  Future<void> _deleteCourse(Map course) async {
    final id = course['id'];
    if (id == null) return;
    final title = course['title'] ?? course['name'] ?? 'ce cours';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le cours'),
        content: Text('Voulez-vous vraiment supprimer « $title » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final res = await http.delete(Uri.parse('$baseUrl/courses/$id'));
      if (res.statusCode == 200) {
        await _fetchCourses();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cours supprimé.')),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec suppression (${res.statusCode}) : ${res.body}')),
        );
      }
    }
  }

  Widget _buildStudentsTab() {
    if (_loadingStudents) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_students.isEmpty) {
      return const Center(child: Text('Aucun étudiant trouvé.'));
    }
    return ListView.builder(
      itemCount: _students.length,
      itemBuilder: (context, index) {
        final s = _students[index] as Map;
        return ListTile(
          leading: CircleAvatar(
            child: Text('${index + 1}'),
          ),
          title: Text(_studentName(s)),
          subtitle: Text(
            'Matricule : ${s['matricule'] ?? '-'} • Promotion : ${s['promotion'] ?? '-'}',
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility),
                tooltip: 'Consulter',
                onPressed: () => _viewStudentDialog(s),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Modifier',
                onPressed: () => _editStudentDialog(s),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Supprimer',
                onPressed: () => _deleteStudent(s),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCoursesTab() {
    if (_loadingCourses) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_courses.isEmpty) {
      return const Center(
        child: Text('Aucun cours trouvé. Ajoutez-en un avec le bouton "+ Cours".'),
      );
    }
    return ListView.builder(
      itemCount: _courses.length,
      itemBuilder: (context, index) {
        final c = _courses[index] as Map;
        final title = c['title'] ?? c['name'] ?? 'Cours sans titre';
        final code = c['code'] ?? '-';
        final credits = c['credits'] ?? c['ponderation'] ?? '-';
        final teacher = c['teacher_name'] ?? 'Non assigné';

        return ListTile(
          leading: CircleAvatar(
            child: Text('${index + 1}'),
          ),
          title: Text('$title'),
          subtitle: Text(
            'Code : $code • Crédits : $credits • Enseignant : $teacher',
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility),
                tooltip: 'Consulter',
                onPressed: () => _viewCourseDialog(c),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Modifier',
                onPressed: () => _editCourseDialog(c),
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Supprimer',
                onPressed: () => _deleteCourse(c),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = _selectedIndex.clamp(0, 1);
    final titles = ['AcadémiX — Étudiants', 'AcadémiX — Cours'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[safeIndex]),
        actions: [
          IconButton(
            onPressed: _checkHealthAndLoadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      floatingActionButton: safeIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _addStudentDialog,
              icon: const Icon(Icons.person_add),
              label: const Text('Étudiant'),
            )
          : FloatingActionButton.extended(
              onPressed: _addCourseDialog,
              icon: const Icon(Icons.book),
              label: const Text('Cours'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (idx) {
          setState(() => _selectedIndex = idx.clamp(0, 1));
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Étudiants',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Cours',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: _isConnected ? Colors.green.shade50 : Colors.red.shade50,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  _isConnected ? Icons.check_circle : Icons.error,
                  color: _isConnected ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_healthStatus)),
              ],
            ),
          ),
          Expanded(
            child: safeIndex == 0 ? _buildStudentsTab() : _buildCoursesTab(),
          ),
        ],
      ),
    );
  }
}