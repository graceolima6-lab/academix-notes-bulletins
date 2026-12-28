import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'bulletin_pdf_service.dart';
import 'views/stats_dashboard_view.dart';
import 'academix_shell.dart';

typedef StudentMap = Map<String, dynamic>;
typedef DynamicList = List<dynamic>;

void main() {
  runApp(const AcademixApp());
}

class AcademixApp extends StatelessWidget {
  const AcademixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bienvenue - Connexion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (innerContext) => LoginPage(
          apiBaseUrl: 'http://localhost:3000',
          onLoginSuccess: (user) {
            Navigator.pushReplacement(
              innerContext,
              MaterialPageRoute(builder: (_) => RolePortalPage(user: user)),
            );
          },
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  final String apiBaseUrl;
  final void Function(Map<String, dynamic> user) onLoginSuccess;

  const LoginPage({
    super.key,
    required this.apiBaseUrl,
    required this.onLoginSuccess,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  String _selectedRole = 'Étudiant';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ignore: unused_element
  void _fillDemo(String email, String password) {
    _emailCtrl.text = email;
    _passwordCtrl.text = password;
    if (email.startsWith('admin@')) {
      _selectedRole = 'Admin';
    } else if (email.startsWith('marc@')) {
      _selectedRole = 'Enseignant';
    } else {
      _selectedRole = 'Étudiant';
    }
    setState(() => _error = null);
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Saisissez votre email et mot de passe.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await http.post(
        Uri.parse('${widget.apiBaseUrl}/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      final dynamic decoded = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      final Map<String, dynamic>? data = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : null;
      if (res.statusCode != 200 || data?['user'] == null) {
        final message = data?['error']?.toString();
        throw Exception(
          (message == null || message.isEmpty)
              ? 'Connexion impossible.'
              : message,
        );
      }
      if (!mounted) return;
      widget.onLoginSuccess(Map<String, dynamic>.from(data!['user'] as Map));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Column(
        children: [
          Container(
            height: 64,
            color: const Color(0xFF0B1220),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: const Row(
              children: [
                Icon(Icons.school_outlined, color: Colors.white),
                SizedBox(width: 10),
                Text(
                  'AcademiX',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Spacer(),
                Text(
                  'Notes & bulletins',
                  style: TextStyle(color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFF111827),
            child: Row(
              children: [
                for (final role in const ['Admin', 'Enseignant', 'Étudiant'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(role),
                      selected: _selectedRole == role,
                      selectedColor: const Color(0xFF2563EB),
                      labelStyle: TextStyle(
                        color: _selectedRole == role
                            ? Colors.white
                            : const Color(0xFFCBD5E1),
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _selectedRole = role),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 820;
                final form = Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x330F172A),
                              blurRadius: 28,
                              offset: Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Color(0xFF0EA5E9),
                                  child: Icon(
                                    Icons.school_outlined,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'ISIG-GOMA',
                                  style: TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'ESPACE ACADÉMIQUE',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                letterSpacing: 1.4,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 26),
                            const Text(
                              'Bienvenue',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Connectez-vous à Academix',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 22),
                            TextField(
                              controller: _emailCtrl,
                              enabled: !_loading,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                labelText: 'Email institutionnel / matricule',
                                prefixIcon: Icon(Icons.mail_outline),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _passwordCtrl,
                              enabled: !_loading,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) {
                                if (!_loading) _login();
                              },
                              decoration: InputDecoration(
                                labelText: 'Mot de passe',
                                prefixIcon: const Icon(Icons.lock_outline),
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  tooltip: _obscure
                                      ? 'Afficher le mot de passe'
                                      : 'Masquer le mot de passe',
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                  onPressed: _loading
                                      ? null
                                      : () => setState(
                                          () => _obscure = !_obscure,
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (_error != null) ...[
                              Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                            ],
                            SizedBox(
                              height: 48,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF2563EB),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: _loading ? null : _login,
                                child: _loading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Se connecter'),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Accès de démonstration',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                OutlinedButton(
                                  onPressed: () => _fillDemo(
                                    'admin@academix.edu',
                                    'admin123',
                                  ),
                                  child: const Text('Admin'),
                                ),
                                OutlinedButton(
                                  onPressed: () =>
                                      _fillDemo('marc@academix.edu', 'prof123'),
                                  child: const Text('Enseignant'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _fillDemo(
                                    'claire@academix.edu',
                                    'etu123',
                                  ),
                                  child: const Text('Étudiant'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );

                if (!wide) return form;
                return Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(48),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                          ),
                        ),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.school_outlined,
                                color: Colors.white,
                                size: 54,
                              ),
                              SizedBox(height: 18),
                              Text(
                                'Notes & bulletins',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 10),
                              Text(
                                'AcadémiX • Groupe 32',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 28),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _LoginFeature(
                                    'Notes',
                                    Icons.grid_on_outlined,
                                  ),
                                  _LoginFeature(
                                    'Bulletins',
                                    Icons.description_outlined,
                                  ),
                                  _LoginFeature(
                                    'Statistiques',
                                    Icons.analytics_outlined,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: form),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginFeature extends StatelessWidget {
  final String label;
  final IconData icon;

  const _LoginFeature(this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x22FFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AcademixPortalPage extends StatefulWidget {
  final Map<String, dynamic>? user;

  const AcademixPortalPage({super.key, this.user});

  @override
  State<AcademixPortalPage> createState() => _AcademixPortalPageState();
}

class _AcademixPortalPageState extends State<AcademixPortalPage> {
  String get apiBaseUrl =>
      kIsWeb ? 'http://localhost:3000/api' : 'http://172.20.10.5:3000/api';
  int _selectedIndex = 0;
  bool _isLoading = false;
  double _moyenneClasse = 0.0;
  double _tauxReussite = 0.0;
  List<dynamic> _top5Students = [];
  bool _isLoadingStats = false;
  // ignore: unused_field
  bool _apiConnected = false;
  String? _errorMessage;
  // ignore: unused_field
  Map<String, dynamic>? _currentUser;

  List<StudentMap> _students = [];
  List<StudentMap> _courses = [];
  List<StudentMap> _grades = [];
  List<StudentMap> _users = [];

  int? _selectedStudentIdForGrades;
  int? _selectedStudentIdForBulletin;

  final Map<int, TextEditingController> _ccCtrls = {};
  final Map<int, TextEditingController> _examCtrls = {};

  final TextEditingController _studentSearchCtrl = TextEditingController();
  final TextEditingController _courseSearchCtrl = TextEditingController();
  final TextEditingController _userSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _fetchAllData();
  }

  void _disposeGradeControllers() {
    for (final c in _ccCtrls.values) {
      c.dispose();
    }
    for (final c in _examCtrls.values) {
      c.dispose();
    }
    _ccCtrls.clear();
    _examCtrls.clear();
  }

  @override
  void dispose() {
    _disposeGradeControllers();
    _studentSearchCtrl.dispose();
    _courseSearchCtrl.dispose();
    _userSearchCtrl.dispose();
    super.dispose();
  }

  int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? fallback;
  }

  double _toDouble(dynamic v, [double fallback = 0.0]) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse('$v'.replaceAll(',', '.')) ?? fallback;
  }

  String _formatCourseLabel(Map<String, dynamic> course) {
    final title = '${course['title'] ?? course['name'] ?? 'Cours'}'.trim();
    final code = '${course['code'] ?? ''}'.trim();
    return code.isEmpty ? title : '$title ($code)';
  }

  List<StudentMap> _sortedStudents() {
    final list = List<StudentMap>.from(_students);
    list.sort((a, b) {
      final matA = '${a['matricule'] ?? ''}';
      final matB = '${b['matricule'] ?? ''}';
      final cmp = matA.compareTo(matB);
      if (cmp != 0) return cmp;
      return _toInt(a['id']).compareTo(_toInt(b['id']));
    });
    return list;
  }

  List<StudentMap> _sortedCourses() {
    final list = List<StudentMap>.from(_courses);
    list.sort((a, b) {
      final codeA = '${a['code'] ?? a['title'] ?? ''}';
      final codeB = '${b['code'] ?? b['title'] ?? ''}';
      final cmp = codeA.compareTo(codeB);
      if (cmp != 0) return cmp;
      return _toInt(a['id']).compareTo(_toInt(b['id']));
    });
    return list;
  }

  String _extractApiError(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        if (decoded['error'] != null) {
          return '${decoded['error']}';
        }
        if (decoded['message'] != null) {
          return '${decoded['message']}';
        }
      }
    } catch (_) {}
    return '$fallback (HTTP ${response.statusCode})';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _fetchAllData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final healthRes = await http.get(Uri.parse('$apiBaseUrl/health'));
      final studentsRes = await http.get(Uri.parse('$apiBaseUrl/students'));
      final coursesRes = await http.get(Uri.parse('$apiBaseUrl/courses'));
      final gradesRes = await http.get(Uri.parse('$apiBaseUrl/grades'));
      final usersRes = await http.get(Uri.parse('$apiBaseUrl/users'));

      if (studentsRes.statusCode != 200) {
        throw Exception(
          _extractApiError(studentsRes, 'Erreur chargement étudiants'),
        );
      }

      final DynamicList rawStudents =
          jsonDecode(studentsRes.body) as DynamicList;
      final parsedStudents = rawStudents
          .map<StudentMap>((item) => StudentMap.from(item as Map))
          .toList();

      var parsedCourses = <StudentMap>[];
      if (coursesRes.statusCode == 200) {
        final DynamicList rawCourses =
            jsonDecode(coursesRes.body) as DynamicList;
        parsedCourses = rawCourses
            .map<StudentMap>((item) => StudentMap.from(item as Map))
            .toList();
      }

      var parsedGrades = <StudentMap>[];
      if (gradesRes.statusCode == 200) {
        final DynamicList rawGrades = jsonDecode(gradesRes.body) as DynamicList;
        parsedGrades = rawGrades
            .map<StudentMap>((item) => StudentMap.from(item as Map))
            .toList();
      }

      var parsedUsers = <StudentMap>[];
      if (usersRes.statusCode == 200) {
        final DynamicList rawUsers = jsonDecode(usersRes.body) as DynamicList;
        parsedUsers = rawUsers
            .map<StudentMap>((item) => StudentMap.from(item as Map))
            .toList();
      }

      if (!mounted) return;

      final sortedSt = List<StudentMap>.from(parsedStudents)
        ..sort(
          (a, b) =>
              '${a['matricule'] ?? ''}'.compareTo('${b['matricule'] ?? ''}'),
        );
      final int? defaultStudentId = sortedSt.isNotEmpty
          ? _toInt(sortedSt.first['id'])
          : null;
      final nextGradeStudentId =
          _selectedStudentIdForGrades ?? defaultStudentId;
      final nextBulletinStudentId =
          _selectedStudentIdForBulletin ?? defaultStudentId;

      setState(() {
        _apiConnected = healthRes.statusCode == 200;
        _students = parsedStudents;
        _courses = parsedCourses;
        _grades = parsedGrades;
        _users = parsedUsers;
        _selectedStudentIdForGrades = nextGradeStudentId;
        _selectedStudentIdForBulletin = nextBulletinStudentId;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apiConnected = false;
        _errorMessage = '$e';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showStudentDetailsDialog(StudentMap student) {
    final fullName = '${student['full_name'] ?? ''}';
    final matricule = '${student['matricule'] ?? ''}';
    final promotion = '${student['promotion'] ?? ''}';
    final emailRaw = student['email']?.toString().trim() ?? '';
    final emailDisplay = emailRaw.isEmpty ? 'Non renseigné' : emailRaw;
    final userId = student['user_id'];

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.person, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(fullName.isEmpty ? 'Détails étudiant' : fullName),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID : ${_toInt(student['id'])}'),
            const SizedBox(height: 8),
            Text('Matricule : $matricule'),
            const SizedBox(height: 8),
            Text('Promotion : $promotion'),
            const SizedBox(height: 8),
            Text('Email : $emailDisplay'),
            const SizedBox(height: 8),
            Text('User ID : ${userId ?? 'Non lié'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _openStudentFormDialog({StudentMap? student}) {
    final isEdit = student != null;
    final formKey = GlobalKey<FormState>();
    final matriculeCtrl = TextEditingController(
      text: '${student?['matricule'] ?? ''}',
    );
    final fullNameCtrl = TextEditingController(
      text: '${student?['full_name'] ?? ''}',
    );
    final promotionCtrl = TextEditingController(
      text: '${student?['promotion'] ?? ''}',
    );
    final emailCtrl = TextEditingController(text: '${student?['email'] ?? ''}');
    bool isSubmitting = false;

    void disposeControllers() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        matriculeCtrl.dispose();
        fullNameCtrl.dispose();
        promotionCtrl.dispose();
        emailCtrl.dispose();
      });
    }

    showDialog<void>(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Modifier lâ€™étudiant' : 'Ajouter un étudiant'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: matriculeCtrl,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Matricule *',
                      hintText: 'Ex: ETU-2026-010',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Matricule requis'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: fullNameCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nom complet *',
                      hintText: 'Ex: Grace Olima',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Nom complet requis'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: promotionCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Promotion *',
                      hintText: 'Ex: L3 Génie Logiciel',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Promotion requise'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Email (optionnel)',
                      hintText: 'etudiant@exemple.com',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) {
                      final trimmed = val?.trim() ?? '';
                      if (trimmed.isEmpty) return null;
                      if (!trimmed.contains('@') || !trimmed.contains('.')) {
                        return 'Adresse email invalide';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting
                  ? null
                  : () {
                      Navigator.pop(dialogCtx);
                      disposeControllers();
                    },
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() => isSubmitting = true);

                      final emailTrimmed = emailCtrl.text.trim();
                      final payload = jsonEncode({
                        'matricule': matriculeCtrl.text.trim(),
                        'full_name': fullNameCtrl.text.trim(),
                        'promotion': promotionCtrl.text.trim(),
                        'email': emailTrimmed.isEmpty ? null : emailTrimmed,
                      });
                      final headers = {'Content-Type': 'application/json'};

                      try {
                        final http.Response res;
                        if (isEdit) {
                          final id = _toInt(student['id']);
                          res = await http.put(
                            Uri.parse('$apiBaseUrl/students/$id'),
                            headers: headers,
                            body: payload,
                          );
                        } else {
                          res = await http.post(
                            Uri.parse('$apiBaseUrl/students'),
                            headers: headers,
                            body: payload,
                          );
                        }

                        if (res.statusCode != 200 && res.statusCode != 201) {
                          throw Exception(
                            _extractApiError(
                              res,
                              isEdit
                                  ? 'Ã‰chec de la modification'
                                  : 'Ã‰chec de lâ€™ajout',
                            ),
                          );
                        }

                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        disposeControllers();
                        await _fetchAllData();
                        if (!mounted) return;
                        _showSnack(
                          isEdit
                              ? 'Ã‰tudiant modifié avec succès'
                              : 'Ã‰tudiant ajouté avec succès',
                        );
                      } catch (e) {
                        if (!mounted || !dialogCtx.mounted) return;
                        setDialogState(() => isSubmitting = false);
                        _showSnack('$e', isError: true);
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEdit ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    ).then((_) => disposeControllers());
  }

  void _confirmDeleteStudent(StudentMap student) {
    final id = _toInt(student['id']);
    final fullName = '${student['full_name'] ?? 'cet étudiant'}';
    final matricule = '${student['matricule'] ?? ''}';
    bool isDeleting = false;

    showDialog<void>(
      context: context,
      barrierDismissible: !isDeleting,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: Text(
            'Voulez-vous vraiment supprimer $fullName ($matricule) de la base de données ?',
          ),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: isDeleting
                  ? null
                  : () async {
                      setDialogState(() => isDeleting = true);
                      try {
                        final res = await http.delete(
                          Uri.parse('$apiBaseUrl/students/$id'),
                        );
                        if (res.statusCode != 200) {
                          throw Exception(
                            _extractApiError(res, 'Ã‰chec de la suppression'),
                          );
                        }
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        await _fetchAllData();
                        if (!mounted) return;
                        _showSnack('Ã‰tudiant supprimé avec succès');
                      } catch (e) {
                        if (!mounted || !dialogCtx.mounted) return;
                        setDialogState(() => isDeleting = false);
                        _showSnack('$e', isError: true);
                      }
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && _students.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _fetchAllData,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    final query = _studentSearchCtrl.text.trim().toLowerCase();
    final filtered = _sortedStudents().where((s) {
      if (query.isEmpty) return true;
      final mat = '${s['matricule'] ?? ''}'.toLowerCase();
      final name = '${s['full_name'] ?? ''}'.toLowerCase();
      final promo = '${s['promotion'] ?? ''}'.toLowerCase();
      final email = '${s['email'] ?? ''}'.toLowerCase();
      return mat.contains(query) ||
          name.contains(query) ||
          promo.contains(query) ||
          email.contains(query);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _studentSearchCtrl,
                  decoration: InputDecoration(
                    labelText:
                        'Rechercher un étudiant (matricule, nom, promotion)',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _studentSearchCtrl.clear();
                              setState(() {});
                            },
                          ),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _openStudentFormDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      query.isEmpty
                          ? 'Aucun étudiant enregistré.'
                          : 'Aucun étudiant trouvé pour Â« ${_studentSearchCtrl.text.trim()} Â».',
                    ),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          onTap: () => _showStudentDetailsDialog(s),
                          leading: CircleAvatar(child: Text('${index + 1}')),
                          title: Text(
                            '${s['full_name'] ?? ''} (${s['matricule'] ?? ''})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('${s['promotion'] ?? ''}'),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                tooltip: 'Détails',
                                icon: const Icon(Icons.visibility),
                                onPressed: () => _showStudentDetailsDialog(s),
                              ),
                              IconButton(
                                tooltip: 'Modifier',
                                icon: const Icon(Icons.edit),
                                onPressed: () =>
                                    _openStudentFormDialog(student: s),
                              ),
                              IconButton(
                                tooltip: 'Supprimer',
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => _confirmDeleteStudent(s),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showCourseDetailsDialog(StudentMap course) {
    final title = '${course['title'] ?? course['name'] ?? 'Cours'}';
    final code = '${course['code'] ?? 'Non renseigné'}';
    final promo =
        '${course['promotion'] ?? course['promo'] ?? 'Non renseignée'}';
    final teacher =
        '${course['teacher_name'] ?? course['teacher'] ?? 'Non assigné'}';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.book, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(child: Text(title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID : ${_toInt(course['id'])}'),
            const SizedBox(height: 8),
            Text('Code : $code'),
            const SizedBox(height: 8),
            Text('Promotion : $promo'),
            const SizedBox(height: 8),
            Text('Enseignant : $teacher'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _openCourseFormDialog({StudentMap? course}) {
    final isEdit = course != null;
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: '${course?['code'] ?? ''}');
    final titleCtrl = TextEditingController(
      text: '${course?['title'] ?? course?['name'] ?? ''}',
    );
    final promoCtrl = TextEditingController(
      text: '${course?['promotion'] ?? course?['promo'] ?? ''}',
    );
    final teacherCtrl = TextEditingController(
      text: '${course?['teacher_name'] ?? course?['teacher'] ?? ''}',
    );
    bool isSubmitting = false;

    void disposeControllers() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        codeCtrl.dispose();
        titleCtrl.dispose();
        promoCtrl.dispose();
        teacherCtrl.dispose();
      });
    }

    showDialog<void>(
      context: context,
      barrierDismissible: !isSubmitting,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Modifier le cours' : 'Ajouter un cours'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: codeCtrl,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Code du cours *',
                      hintText: 'Ex: INF301',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Code requis'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Intitulé du cours *',
                      hintText: 'Ex: Développement Mobile',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Intitulé requis'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: promoCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Promotion *',
                      hintText: 'Ex: L3 Génie Logiciel',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Promotion requise'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: teacherCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Enseignant (optionnel)',
                      hintText: 'Ex: Prof. Kalonji',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                disposeControllers();
              },
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                // Branchez ici l'appel POST/PUT vers $apiBaseUrl/courses selon votre API
              },
              child: Text(isEdit ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteCourse(StudentMap course) {
    final id = _toInt(course['id']);
    final title = '${course['title'] ?? course['name'] ?? 'ce cours'}';
    bool isDeleting = false;

    showDialog<void>(
      context: context,
      barrierDismissible: !isDeleting,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: Text('Voulez-vous vraiment supprimer Â« $title Â» ?'),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: isDeleting
                  ? null
                  : () async {
                      setDialogState(() => isDeleting = true);
                      try {
                        final res = await http.delete(
                          Uri.parse('$apiBaseUrl/courses/$id'),
                        );
                        if (res.statusCode != 200) {
                          throw Exception(
                            _extractApiError(res, 'Ã‰chec de la suppression'),
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _fetchAllData();
                        _showSnack('Cours supprimé avec succès');
                      } catch (e) {
                        setDialogState(() => isDeleting = false);
                        _showSnack('$e', isError: true);
                      }
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoursesTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final query = _courseSearchCtrl.text.trim().toLowerCase();
    final filtered = _sortedCourses().where((c) {
      if (query.isEmpty) return true;
      final code = '${c['code'] ?? ''}'.toLowerCase();
      final title = '${c['title'] ?? c['name'] ?? ''}'.toLowerCase();
      final teacher = '${c['teacher_name'] ?? c['teacher'] ?? ''}'
          .toLowerCase();
      return code.contains(query) ||
          title.contains(query) ||
          teacher.contains(query);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _courseSearchCtrl,
                  decoration: const InputDecoration(
                    labelText:
                        'Rechercher un cours (code, intitulé, enseignant)',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _openCourseFormDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('Aucun cours trouvé.'))
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final c = filtered[index];
                      final teacher =
                          '${c['teacher_name'] ?? c['teacher'] ?? 'Non assigné'}';
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${index + 1}')),
                          title: Text(
                            _formatCourseLabel(c),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Enseignant : $teacher'),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                tooltip: 'Détails',
                                icon: const Icon(Icons.visibility),
                                onPressed: () => _showCourseDetailsDialog(c),
                              ),
                              IconButton(
                                tooltip: 'Modifier',
                                icon: const Icon(Icons.edit),
                                onPressed: () =>
                                    _openCourseFormDialog(course: c),
                              ),
                              IconButton(
                                tooltip: 'Supprimer',
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => _confirmDeleteCourse(c),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  double _computeAverage(Map<String, dynamic> data, double cc, double exam) {
    final ccW = _toDouble(data['cc_weight'], 0.4);
    final exW = _toDouble(data['exam_weight'], 0.6);
    return (cc * ccW) + (exam * exW);
  }

  StudentMap? _findGrade(int studentId, int courseId) {
    for (final g in _grades) {
      if (_toInt(g['student_id']) == studentId &&
          _toInt(g['course_id']) == courseId) {
        return g;
      }
    }
    return null;
  }

  TextEditingController _getCcCtrl(int courseId, StudentMap? existing) {
    return _ccCtrls.putIfAbsent(
      courseId,
      () => TextEditingController(
        text: existing?['cc_score'] != null ? '${existing!['cc_score']}' : '',
      ),
    );
  }

  TextEditingController _getExamCtrl(int courseId, StudentMap? existing) {
    return _examCtrls.putIfAbsent(
      courseId,
      () => TextEditingController(
        text: existing?['exam_score'] != null
            ? '${existing!['exam_score']}'
            : '',
      ),
    );
  }

  void _resetGradeControllersForStudent(int studentId) {
    _disposeGradeControllers();
    for (final course in _sortedCourses()) {
      final cid = _toInt(course['id']);
      final g = _findGrade(studentId, cid);
      _getCcCtrl(cid, g);
      _getExamCtrl(cid, g);
    }
  }

  Future<void> _saveCourseGrade(int studentId, StudentMap course) async {
    final courseId = _toInt(course['id']);
    final ccText = _ccCtrls[courseId]?.text.trim().replaceAll(',', '.') ?? '';
    final examText =
        _examCtrls[courseId]?.text.trim().replaceAll(',', '.') ?? '';
    final cc = double.tryParse(ccText);
    final exam = double.tryParse(examText);

    if (cc == null ||
        exam == null ||
        cc < 0 ||
        cc > 20 ||
        exam < 0 ||
        exam > 20) {
      _showSnack(
        'Entrez des notes valides entre 0 et 20 pour CC et Examen.',
        isError: true,
      );
      return;
    }

    try {
      final res = await http.post(
        Uri.parse('$apiBaseUrl/grades'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'course_id': courseId,
          'cc_score': cc,
          'exam_score': exam,
        }),
      );

      if (res.statusCode != 200 && res.statusCode != 201) {
        throw Exception(_extractApiError(res, 'Ã‰chec de lâ€™enregistrement'));
      }

      await _fetchAllData();
      _resetGradeControllersForStudent(studentId);
      _showSnack('Note enregistrée pour ${_formatCourseLabel(course)}.');
    } catch (e) {
      _showSnack('$e', isError: true);
    }
  }

  // ignore: unused_element
  Widget _buildGradesEntryTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final students = _sortedStudents();
    final courses = _sortedCourses();

    if (students.isEmpty || courses.isEmpty) {
      return const Center(
        child: Text('Ajoutez dâ€™abord des étudiants et des cours.'),
      );
    }

    final studentId =
        _selectedStudentIdForGrades ?? _toInt(students.first['id']);
    if (_ccCtrls.isEmpty && _examCtrls.isEmpty) {
      _resetGradeControllersForStudent(studentId);
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<int>(
            initialValue: studentId,
            decoration: const InputDecoration(
              labelText: 'Sélectionner un étudiant',
              border: OutlineInputBorder(),
            ),
            items: students.map((s) {
              final id = _toInt(s['id']);
              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  '${s['full_name'] ?? ''} (${s['matricule'] ?? ''})',
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val == null) return;
              setState(() {
                _selectedStudentIdForGrades = val;
                _resetGradeControllersForStudent(val);
              });
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: courses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final course = courses[index];
                final courseId = _toInt(course['id']);
                final existing = _findGrade(studentId, courseId);
                final ccCtrl = _getCcCtrl(courseId, existing);
                final examCtrl = _getExamCtrl(courseId, existing);

                final ccVal = double.tryParse(
                  ccCtrl.text.trim().replaceAll(',', '.'),
                );
                final examVal = double.tryParse(
                  examCtrl.text.trim().replaceAll(',', '.'),
                );
                final hasBoth = ccVal != null && examVal != null;
                final previewAvg = hasBoth
                    ? _computeAverage(course, ccVal, examVal)
                    : null;

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(child: Text('${index + 1}')),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formatCourseLabel(course),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (previewAvg != null)
                                Text(
                                  'Moyenne aperçu : ${previewAvg.toStringAsFixed(2)} / 20',
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: ccCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'CC /20',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: examCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Exam /20',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () => _saveCourseGrade(studentId, course),
                          child: const Text('Enregistrer'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadStats() async {
    setState(() => _isLoadingStats = true);
    try {
      final response = await http.get(Uri.parse('$apiBaseUrl/stats'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _moyenneClasse = (data['moyenneClasse'] ?? 0).toDouble();
          _tauxReussite = (data['tauxReussite'] ?? 0).toDouble();
          _top5Students = data['top5'] ?? [];
        });
      }
    } catch (e) {
      debugPrint('Erreur chargement stats : $e');
    } finally {
      setState(() => _isLoadingStats = false);
    }
  }

  // ignore: unused_element
  Widget _buildStatsDashboard() {
    if (_isLoadingStats) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tableau de bord Statistique',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Actualiser les statistiques',
                onPressed: _loadStats,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  title: 'Moyenne de la classe',
                  value: '${_moyenneClasse.toStringAsFixed(2)} / 20',
                  icon: Icons.analytics_outlined,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildKpiCard(
                  title: 'Taux de réussite',
                  value: '${_tauxReussite.toStringAsFixed(1)} %',
                  icon: Icons.check_circle_outline,
                  color: _tauxReussite >= 50 ? Colors.green : Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Top 5 des étudiants',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: _top5Students.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Aucune note enregistrée pour le moment.'),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _top5Students.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final student = _top5Students[index];
                      final rank = index + 1;
                      final moyenne =
                          double.tryParse(student['moyenne'].toString()) ?? 0.0;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: rank == 1
                              ? Colors.amber
                              : (rank == 2
                                    ? Colors.grey.shade400
                                    : (rank == 3
                                          ? Colors.brown.shade300
                                          : Colors.indigo.shade50)),
                          child: Text(
                            '#$rank',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: rank <= 3 ? Colors.white : Colors.indigo,
                            ),
                          ),
                        ),
                        title: Text(
                          '${student['nom'] ?? ''} ${student['prenom'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Matricule : ${student['matricule'] ?? '-'}',
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: moyenne >= 10
                                ? Colors.green.withValues(alpha: 0.12)
                                : Colors.red.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ), // BoxDecoration
                          child: Text(
                            '${moyenne.toStringAsFixed(2)} / 20',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: moyenne >= 10
                                  ? Colors.green.shade800
                                  : Colors.red,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: Colors.grey.shade700)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  Widget _buildBulletinsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final students = _sortedStudents();
    if (students.isEmpty) {
      return const Center(child: Text('Aucun étudiant disponible.'));
    }

    final validStudentIds = students.map((s) => _toInt(s['id'])).toSet();
    final studentId =
        (_selectedStudentIdForBulletin != null &&
            validStudentIds.contains(_selectedStudentIdForBulletin))
        ? _selectedStudentIdForBulletin!
        : _toInt(students.first['id']);
    final student = students.firstWhere(
      (s) => _toInt(s['id']) == studentId,
      orElse: () => students.first,
    );

    final courses = _sortedCourses();
    double totalWeighted = 0.0;
    double totalCredits = 0.0;

    final rows = courses.map((course) {
      final courseId = _toInt(course['id']);
      final grade = _findGrade(studentId, courseId);
      final rawCc = grade?['cc_score'];
      final rawExam = grade?['exam_score'];
      final cc = rawCc != null ? _toDouble(rawCc) : null;
      final exam = rawExam != null ? _toDouble(rawExam) : null;
      final credit = _toDouble(course['credits'], 1.0);
      final avg = (cc != null && exam != null)
          ? _computeAverage(course, cc, exam)
          : null;

      if (avg != null && credit > 0) {
        totalWeighted += avg * credit;
        totalCredits += credit;
      }

      return {
        'code': '${course['code'] ?? ''}',
        'title': '${course['title'] ?? course['name'] ?? 'Cours'}',
        'credit': credit,
        'cc': cc,
        'exam': exam,
        'avg': avg,
      };
    }).toList();

    final generalAvg = totalCredits > 0 ? totalWeighted / totalCredits : 0.0;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<int>(
            initialValue: studentId,
            decoration: const InputDecoration(
              labelText: 'Bulletin de lâ€™étudiant',
              border: OutlineInputBorder(),
            ),
            items: students.map((s) {
              final id = _toInt(s['id']);
              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  '${s['full_name'] ?? ''} (${s['matricule'] ?? ''})',
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedStudentIdForBulletin = val);
              }
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${student['full_name'] ?? ''} - ${student['promotion'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () async {
                  final pdfGrades = rows.map((row) {
                    final map = Map<String, dynamic>.from(row);
                    return {
                      'code': map['code'] ?? map['course_code'] ?? '',
                      'title':
                          map['title'] ??
                          map['course_title'] ??
                          map['name'] ??
                          '',
                      'cc_score': map['cc_score'] ?? 0.0,
                      'exam_score': map['exam_score'] ?? 0.0,
                      'average': map['average'] ?? map['final_score'] ?? 0.0,
                    };
                  }).toList();

                  await BulletinPdfService.exportBulletinPdf(
                    studentName: '${student['full_name'] ?? ''}',
                    matricule: '${student['matricule'] ?? ''}',
                    promotion: '${student['promotion'] ?? ''}',
                    grades: pdfGrades,
                    generalAverage: generalAvg,
                  );
                },
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Exporter PDF'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Moyenne générale : ${generalAvg.toStringAsFixed(2)} / 20',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final r = rows[index];
                final cc = r['cc'] as double?;
                final exam = r['exam'] as double?;
                final avg = r['avg'] as double?;
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    title: Text('${r['title']} (${r['code']})'),
                    subtitle: Text(
                      'CC : ${cc != null ? cc.toStringAsFixed(2) : '-'} | Examen : ${exam != null ? exam.toStringAsFixed(2) : '-'}',
                    ),
                    trailing: Text(
                      avg != null ? 'Moy. ${avg.toStringAsFixed(2)} / 20' : '-',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  } // <-- accolade fermante manquante de _buildBulletinsTab()

  final List<Enseignant> _teachers = [
    Enseignant(
      id: 'ENS-01',
      nomComplet: 'Dr. Jean Mukendi',
      email: 'j.mukendi@academix.edu',
      specialite: 'Mathématiques & Algèbre',
      statut: 'Actif',
    ),
    Enseignant(
      id: 'ENS-02',
      nomComplet: 'Prof. Claire Kabongo',
      email: 'c.kabongo@academix.edu',
      specialite: 'Informatique & Bases de données',
      statut: 'Actif',
    ),
  ];
  final TextEditingController _teacherSearchCtrl = TextEditingController();

  void _consultTeacher(Enseignant teacher) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fiche enseignant'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID : ${teacher.id}'),
            const SizedBox(height: 6),
            Text(
              'Nom complet : ${teacher.nomComplet}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text('Email : ${teacher.email}'),
            const SizedBox(height: 6),
            Text('Spécialité : ${teacher.specialite}'),
            const SizedBox(height: 6),
            Text('Statut : ${teacher.statut}'),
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

  void _openTeacherForm({Enseignant? existing}) {
    final nameCtrl = TextEditingController(text: existing?.nomComplet ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final specCtrl = TextEditingController(text: existing?.specialite ?? '');
    String statut = existing?.statut ?? 'Actif';
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Ajouter un enseignant'
                : 'Modifier l\'enseignant',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Nom complet',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nom obligatoire'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Email obligatoire'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: specCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Spécialité',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Spécialité obligatoire'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: statut,
                    decoration: const InputDecoration(
                      labelText: 'Statut',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Actif', child: Text('Actif')),
                      DropdownMenuItem(
                        value: 'Inactif',
                        child: Text('Inactif'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => statut = val);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final nextNumber = _teachers.length + 1;
                final newId =
                    existing?.id ??
                    'ENS-${nextNumber.toString().padLeft(2, '0')}';
                final updated = Enseignant(
                  id: newId,
                  nomComplet: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  specialite: specCtrl.text.trim(),
                  statut: statut,
                );
                setState(() {
                  if (existing == null) {
                    _teachers.add(updated);
                  } else {
                    final idx = _teachers.indexWhere(
                      (t) => t.id == existing.id,
                    );
                    if (idx != -1) _teachers[idx] = updated;
                  }
                });
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.save_outlined),
              label: Text(existing == null ? 'Ajouter' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteTeacher(Enseignant teacher) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'enseignant'),
        content: Text(
          'Voulez-vous vraiment supprimer Â« ${teacher.nomComplet} Â» ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                _teachers.removeWhere((t) => t.id == teacher.id);
              });
              Navigator.pop(ctx);
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Widget _buildTeachersTab() {
    final query = _teacherSearchCtrl.text.trim().toLowerCase();
    final filteredTeachers = _teachers.where((teacher) {
      if (query.isEmpty) return true;
      return teacher.nomComplet.toLowerCase().contains(query) ||
          teacher.specialite.toLowerCase().contains(query) ||
          teacher.email.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _teacherSearchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Rechercher par nom, spécialité ou email...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _teacherSearchCtrl.clear();
                              setState(() {});
                            },
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _openTeacherForm(),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Liste des enseignants (${filteredTeachers.length})',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filteredTeachers.isEmpty
              ? Center(
                  child: Text(
                    query.isEmpty
                        ? 'Aucun enseignant. Cliquez sur Â« Ajouter Â» pour commencer.'
                        : 'Aucun enseignant trouvé pour Â« ${_teacherSearchCtrl.text} Â».',
                  ),
                )
              : ListView.builder(
                  itemCount: filteredTeachers.length,
                  itemBuilder: (context, index) {
                    final teacher = filteredTeachers[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            teacher.nomComplet.isNotEmpty
                                ? teacher.nomComplet[0].toUpperCase()
                                : '?',
                          ),
                        ),
                        title: Text(
                          teacher.nomComplet,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${teacher.specialite} â€¢ ${teacher.statut}',
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            TextButton.icon(
                              onPressed: () => _consultTeacher(teacher),
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 18,
                              ),
                              label: const Text('Consulter'),
                            ),
                            IconButton(
                              onPressed: () =>
                                  _openTeacherForm(existing: teacher),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Modifier',
                            ),
                            IconButton(
                              onPressed: () => _confirmDeleteTeacher(teacher),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              tooltip: 'Supprimer',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    final query = _userSearchCtrl.text.trim().toLowerCase();
    final users = _users.where((user) {
      if (query.isEmpty) return true;
      return '${user['name'] ?? ''}'.toLowerCase().contains(query) ||
          '${user['email'] ?? ''}'.toLowerCase().contains(query) ||
          '${user['role'] ?? ''}'.toLowerCase().contains(query);
    }).toList();

    Future<void> editUser([StudentMap? existing]) async {
      final nameCtrl = TextEditingController(
        text: '${existing?['name'] ?? ''}',
      );
      final emailCtrl = TextEditingController(
        text: '${existing?['email'] ?? ''}',
      );
      final passwordCtrl = TextEditingController();
      var role = '${existing?['role'] ?? 'student'}';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(
              existing == null
                  ? 'Ajouter un utilisateur'
                  : 'Modifier l’utilisateur',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                TextField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe'),
                ),
                DropdownButton<String>(
                  value: role,
                  items: const [
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    DropdownMenuItem(
                      value: 'teacher',
                      child: Text('Enseignant'),
                    ),
                    DropdownMenuItem(value: 'student', child: Text('Étudiant')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => role = value ?? role),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () async {
                  final body = {
                    'name': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'password': passwordCtrl.text,
                    'role': role,
                  };
                  final res = existing == null
                      ? await http.post(
                          Uri.parse('$apiBaseUrl/users'),
                          headers: const {'Content-Type': 'application/json'},
                          body: jsonEncode(body),
                        )
                      : await http.put(
                          Uri.parse('$apiBaseUrl/users/${existing['id']}'),
                          headers: const {'Content-Type': 'application/json'},
                          body: jsonEncode(body),
                        );
                  if (res.statusCode == 200 || res.statusCode == 201) {
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    await _fetchAllData();
                  }
                },
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      );
      nameCtrl.dispose();
      emailCtrl.dispose();
      passwordCtrl.dispose();
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userSearchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Rechercher un utilisateur',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => editUser(),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: users
                  .map(
                    (user) => Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text('${user['name'] ?? ''}'),
                        subtitle: Text(
                          '${user['email'] ?? ''} • ${user['role'] ?? ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => editUser(user),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Supprimer',
                              onPressed: () async {
                                final res = await http.delete(
                                  Uri.parse('$apiBaseUrl/users/${user['id']}'),
                                );
                                if (res.statusCode != 200) {
                                  if (!mounted) return;
                                  _showSnack(
                                    _extractApiError(
                                      res,
                                      'Suppression impossible',
                                    ),
                                    isError: true,
                                  );
                                  return;
                                }
                                await _fetchAllData();
                                if (!mounted) return;
                                _showSnack('Utilisateur supprimé.');
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      _buildStudentsTab(),
      _buildCoursesTab(),
      _buildTeachersTab(),
      _buildGradesEntryTab(),
      _buildBulletinsTab(),
      _buildUsersTab(),
      StatsDashboardView(
        apiBaseUrl: kIsWeb
            ? 'http://localhost:3000'
            : 'http://172.20.10.5:3000',
      ),
    ];
    final safeIndex = _selectedIndex.clamp(0, tabs.length - 1);
    final width = MediaQuery.sizeOf(context).width;
    final destinations = const [
      NavigationRailDestination(
        icon: Icon(Icons.people_outline),
        selectedIcon: Icon(Icons.people),
        label: Text('Étudiants'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.book_outlined),
        selectedIcon: Icon(Icons.book),
        label: Text('Cours'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.school_outlined),
        selectedIcon: Icon(Icons.school),
        label: Text('Enseignants'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.grade_outlined),
        selectedIcon: Icon(Icons.grade),
        label: Text('Notes'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.article_outlined),
        selectedIcon: Icon(Icons.article),
        label: Text('Bulletins'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.manage_accounts_outlined),
        selectedIcon: Icon(Icons.manage_accounts),
        label: Text('Utilisateurs'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.analytics_outlined),
        selectedIcon: Icon(Icons.analytics),
        label: Text('Statistiques'),
      ),
    ];

    Widget sidebar() => Container(
      width: 220,
      color: const Color(0xFF0F172A),
      child: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'AcadémiX',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ...List.generate(destinations.length, (index) {
              final labels = [
                'Étudiants',
                'Cours',
                'Enseignants',
                'Notes',
                'Bulletins',
                'Utilisateurs',
                'Statistiques',
              ];
              final icons = [
                Icons.people,
                Icons.book,
                Icons.school,
                Icons.grade,
                Icons.article,
                Icons.manage_accounts,
                Icons.analytics,
              ];
              return ListTile(
                selected: safeIndex == index,
                selectedTileColor: const Color(0xFF312E81),
                leading: Icon(icons[index], color: Colors.white),
                title: Text(
                  labels[index],
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () => setState(() => _selectedIndex = index),
              );
            }),
          ],
        ),
      ),
    );

    final content = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : tabs[safeIndex];

    if (width >= 900) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Administration AcadémiX'),
          backgroundColor: const Color(0xFFF8FAFC),
        ),
        body: Row(
          children: [
            sidebar(),
            Expanded(child: content),
          ],
        ),
      );
    }

    if (width >= 700) {
      return Scaffold(
        appBar: AppBar(title: const Text('Administration AcadémiX')),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: safeIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              labelType: NavigationRailLabelType.all,
              destinations: destinations,
            ),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Administration AcadémiX')),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              const ListTile(
                title: Text(
                  'AcadémiX',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.people),
                title: const Text('Étudiants'),
                selected: safeIndex == 0,
                onTap: () {
                  setState(() => _selectedIndex = 0);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.book),
                title: const Text('Cours'),
                selected: safeIndex == 1,
                onTap: () {
                  setState(() => _selectedIndex = 1);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.school),
                title: const Text('Enseignants'),
                selected: safeIndex == 2,
                onTap: () {
                  setState(() => _selectedIndex = 2);
                  Navigator.pop(context);
                },
              ),
              for (final item in [
                (3, Icons.grade, 'Notes'),
                (4, Icons.article, 'Bulletins'),
                (5, Icons.manage_accounts, 'Utilisateurs'),
                (6, Icons.analytics, 'Statistiques'),
              ])
                ListTile(
                  leading: Icon(item.$2),
                  title: Text(item.$3),
                  selected: safeIndex == item.$1,
                  onTap: () {
                    setState(() => _selectedIndex = item.$1);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
      body: content,
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'Étudiants'),
          NavigationDestination(icon: Icon(Icons.book), label: 'Cours'),
          NavigationDestination(icon: Icon(Icons.school), label: 'Enseignants'),
          NavigationDestination(icon: Icon(Icons.grade), label: 'Notes'),
          NavigationDestination(icon: Icon(Icons.article), label: 'Bulletins'),
          NavigationDestination(
            icon: Icon(Icons.manage_accounts),
            label: 'Utilisateurs',
          ),
          NavigationDestination(icon: Icon(Icons.analytics), label: 'Stats'),
        ],
      ),
    );
  }
}

class RolePortalPage extends StatelessWidget {
  final Map<String, dynamic> user;

  const RolePortalPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final role = '${user['role'] ?? ''}'.toLowerCase();
    if (role == 'admin') {
      return AcademixShell(
        user: user,
        adminContent: AcademixPortalPage(user: user),
      );
    }
    return AcademixShell(user: user);
  }
}

class RoleWorkspacePage extends StatefulWidget {
  final Map<String, dynamic> user;

  const RoleWorkspacePage({super.key, required this.user});

  @override
  State<RoleWorkspacePage> createState() => _RoleWorkspacePageState();
}

class _RoleWorkspacePageState extends State<RoleWorkspacePage> {
  String get apiBaseUrl =>
      kIsWeb ? 'http://localhost:3000/api' : 'http://172.20.10.5:3000/api';

  bool _loading = true;
  String? _error;
  List<dynamic> _courses = [];
  List<dynamic> _grades = [];
  Map<String, dynamic>? _bulletin;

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
      final role = '${widget.user['role'] ?? ''}'.toLowerCase();
      final coursesRes = await http.get(Uri.parse('$apiBaseUrl/courses'));
      if (coursesRes.statusCode != 200) {
        throw Exception('Chargement des cours impossible.');
      }
      final courses = jsonDecode(coursesRes.body) as List<dynamic>;

      if (role == 'student') {
        final studentsRes = await http.get(Uri.parse('$apiBaseUrl/students'));
        if (studentsRes.statusCode == 200) {
          final students = jsonDecode(studentsRes.body) as List<dynamic>;
          dynamic match;
          for (final item in students) {
            final student = item as Map;
            if ('${student['email'] ?? ''}'.toLowerCase() ==
                    '${widget.user['email'] ?? ''}'.toLowerCase() ||
                '${student['full_name'] ?? ''}'.toLowerCase() ==
                    '${widget.user['name'] ?? ''}'.toLowerCase()) {
              match = student;
              break;
            }
          }
          if (match != null) {
            final bulletinRes = await http.get(
              Uri.parse('$apiBaseUrl/bulletins/${match['id']}'),
            );
            if (bulletinRes.statusCode == 200) {
              _bulletin = Map<String, dynamic>.from(
                jsonDecode(bulletinRes.body) as Map,
              );
            }
          }
        }
      } else {
        final gradesRes = await http.get(Uri.parse('$apiBaseUrl/grades'));
        if (gradesRes.statusCode == 200) {
          _grades = jsonDecode(gradesRes.body) as List<dynamic>;
        }
      }

      if (!mounted) return;
      setState(() {
        _courses = courses;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  double _weightedAverage(Map<String, dynamic> course) {
    final cc = _toDouble(course['cc_score']);
    final exam = _toDouble(course['exam_score']);
    final ccWeight = _toDouble(course['cc_weight'], 0.4);
    final examWeight = _toDouble(course['exam_weight'], 0.6);
    return cc * ccWeight + exam * examWeight;
  }

  double _toDouble(dynamic value, [double fallback = 0]) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final role = '${widget.user['role'] ?? ''}'.toLowerCase();
    final isStudent = role == 'student';
    final title = isStudent ? 'Espace étudiant' : 'Espace enseignant';
    final width = MediaQuery.sizeOf(context).width;
    final nav = NavigationRail(
      selectedIndex: 0,
      labelType: NavigationRailLabelType.all,
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.dashboard_outlined),
          label: Text('Tableau'),
        ),
      ],
      onDestinationSelected: (_) {},
    );

    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(child: Text(_error!))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour ${widget.user['name'] ?? ''}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                if (isStudent && _bulletin != null) ...[
                  Text(
                    'Bulletin',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () {
                      final student = Map<String, dynamic>.from(
                        _bulletin!['student'] as Map,
                      );
                      final summary = Map<String, dynamic>.from(
                        _bulletin!['summary'] as Map,
                      );
                      BulletinPdfService.exportBulletinPdf(
                        studentName: '${student['full_name'] ?? ''}',
                        matricule: '${student['matricule'] ?? ''}',
                        promotion: '${student['promotion'] ?? ''}',
                        grades: _bulletin!['courses'] as List<dynamic>,
                        generalAverage: (summary['general_average'] as num)
                            .toDouble(),
                      );
                    },
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Exporter le bulletin PDF'),
                  ),
                  const SizedBox(height: 8),
                  ...((_bulletin!['courses'] as List<dynamic>? ?? []).map(
                    (item) => Card(
                      child: ListTile(
                        title: Text('${(item as Map)['title'] ?? ''}'),
                        subtitle: Text(
                          'Moyenne : ${((item['course_average'] ?? 0) as num).toStringAsFixed(2)}',
                        ),
                      ),
                    ),
                  )),
                ] else if (!isStudent) ...[
                  Text(
                    'Notes disponibles',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  ..._grades.map((item) {
                    final grade = Map<String, dynamic>.from(item as Map);
                    return Card(
                      child: ListTile(
                        title: Text('${grade['student_name'] ?? ''}'),
                        subtitle: Text(
                          '${grade['code'] ?? ''} • CC ${grade['cc_score']} • Examen ${grade['exam_score']}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_weightedAverage(grade).toStringAsFixed(2)),
                            IconButton(
                              tooltip: 'Modifier la note',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () async {
                                final ccCtrl = TextEditingController(
                                  text: '${grade['cc_score'] ?? ''}',
                                );
                                final examCtrl = TextEditingController(
                                  text: '${grade['exam_score'] ?? ''}',
                                );
                                await showDialog<void>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Modifier les notes'),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextField(
                                          controller: ccCtrl,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'CC',
                                          ),
                                        ),
                                        TextField(
                                          controller: examCtrl,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: 'Examen',
                                          ),
                                        ),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext),
                                        child: const Text('Annuler'),
                                      ),
                                      FilledButton(
                                        onPressed: () async {
                                          final res = await http.post(
                                            Uri.parse('$apiBaseUrl/grades'),
                                            headers: const {
                                              'Content-Type':
                                                  'application/json',
                                            },
                                            body: jsonEncode({
                                              'student_id': grade['student_id'],
                                              'course_id': grade['course_id'],
                                              'cc_score': ccCtrl.text,
                                              'exam_score': examCtrl.text,
                                            }),
                                          );
                                          if (res.statusCode == 200 &&
                                              dialogContext.mounted) {
                                            Navigator.pop(dialogContext);
                                          }
                                          await _load();
                                        },
                                        child: const Text('Enregistrer'),
                                      ),
                                    ],
                                  ),
                                );
                                ccCtrl.dispose();
                                examCtrl.dispose();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ] else
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Bulletin indisponible pour ce compte.'),
                    ),
                  ),
                const SizedBox(height: 20),
                Text('Cours', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ..._courses.map(
                  (item) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.menu_book_outlined),
                      title: Text('${(item)['title'] ?? ''}'),
                      subtitle: Text(
                        '${item['code'] ?? ''} • ${item['promotion'] ?? ''}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: width >= 700
          ? Row(
              children: [
                nav,
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
    );
  }
}

class Enseignant {
  final String id;
  final String nomComplet;
  final String email;
  final String specialite;
  final String statut;

  const Enseignant({
    required this.id,
    required this.nomComplet,
    required this.email,
    required this.specialite,
    required this.statut,
  });

  Enseignant copyWith({
    String? id,
    String? nomComplet,
    String? email,
    String? specialite,
    String? statut,
  }) {
    return Enseignant(
      id: id ?? this.id,
      nomComplet: nomComplet ?? this.nomComplet,
      email: email ?? this.email,
      specialite: specialite ?? this.specialite,
      statut: statut ?? this.statut,
    );
  }
}

class EnseignantTab extends StatefulWidget {
  const EnseignantTab({super.key});

  @override
  State<EnseignantTab> createState() => _EnseignantTabState();
}

class _EnseignantTabState extends State<EnseignantTab> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _searchQuery = '';
  int _nextIdCounter = 4;

  final List<Enseignant> _enseignants = [
    const Enseignant(
      id: 'ENS-01',
      nomComplet: 'Dr. Jean Mukendi',
      email: 'j.mukendi@academix.edu',
      specialite: 'Mathématiques & Algèbre',
      statut: 'Actif',
    ),
    const Enseignant(
      id: 'ENS-02',
      nomComplet: 'Prof. Claire Kabongo',
      email: 'c.kabongo@academix.edu',
      specialite: 'Informatique & Bases de données',
      statut: 'Actif',
    ),
    const Enseignant(
      id: 'ENS-03',
      nomComplet: 'M. Patrick Bahati',
      email: 'p.bahati@academix.edu',
      specialite: 'Physique Appliquée',
      statut: 'En congé',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<Enseignant> get _filteredEnseignants {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _enseignants;
    return _enseignants.where((e) {
      return e.nomComplet.toLowerCase().contains(q) ||
          e.email.toLowerCase().contains(q) ||
          e.specialite.toLowerCase().contains(q) ||
          e.id.toLowerCase().contains(q);
    }).toList();
  }

  String _generateNextId() {
    final code = 'ENS-${_nextIdCounter.toString().padLeft(2, '0')}';
    _nextIdCounter++;
    return code;
  }

  void _consultEnseignant(Enseignant enseignant) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fiche enseignant'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Matricule : ${enseignant.id}'),
            const SizedBox(height: 8),
            Text(
              enseignant.nomComplet,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text('Spécialité : ${enseignant.specialite}'),
            const SizedBox(height: 4),
            Text('Email : ${enseignant.email}'),
            const SizedBox(height: 4),
            Text('Statut : ${enseignant.statut}'),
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

  Future<void> _openEnseignantForm({Enseignant? existing}) async {
    final nomCtrl = TextEditingController(text: existing?.nomComplet ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final specCtrl = TextEditingController(text: existing?.specialite ?? '');
    String statut = existing?.statut ?? 'Actif';
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<Enseignant>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? 'Ajouter un enseignant'
                    : 'Modifier l\'enseignant',
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nomCtrl,
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nom complet',
                          hintText: 'Ex. : Dr. Jean Mukendi',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Champ obligatoire'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email institutionnel',
                          hintText: 'nom@academix.edu',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final value = v?.trim() ?? '';
                          if (value.isEmpty) return 'Champ obligatoire';
                          if (!value.contains('@') || !value.contains('.')) {
                            return 'Email invalide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: specCtrl,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Spécialité / Matière',
                          hintText: 'Ex. : Mathématiques',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Champ obligatoire'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: statut,
                        decoration: const InputDecoration(
                          labelText: 'Statut',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Actif',
                            child: Text('Actif'),
                          ),
                          DropdownMenuItem(
                            value: 'En congé',
                            child: Text('En congé'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => statut = val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final saved = Enseignant(
                      id: existing?.id ?? _generateNextId(),
                      nomComplet: nomCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      specialite: specCtrl.text.trim(),
                      statut: statut,
                    );
                    Navigator.pop(context, saved);
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: Text(existing == null ? 'Ajouter' : 'Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nomCtrl.dispose();
      emailCtrl.dispose();
      specCtrl.dispose();
    });

    if (result != null && mounted) {
      setState(() {
        if (existing == null) {
          _enseignants.insert(0, result);
        } else {
          final idx = _enseignants.indexWhere((e) => e.id == existing.id);
          if (idx != -1) _enseignants[idx] = result;
        }
      });
    }
  }

  Future<void> _confirmAndDeleteEnseignant(Enseignant enseignant) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'enseignant'),
        content: Text(
          'Voulez-vous vraiment retirer Â« ${enseignant.nomComplet} Â» (${enseignant.id}) ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _enseignants.removeWhere((e) => e.id == enseignant.id);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${enseignant.nomComplet} retiré de la liste.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _enseignants.length;
    final actifs = _enseignants.where((e) => e.statut == 'Actif').length;
    final filtered = _filteredEnseignants;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runAlignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gestion des Enseignants',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$total enregistrés â€¢ $actifs actifs â€¢ ${filtered.length} affichés',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () => _openEnseignantForm(),
                icon: const Icon(Icons.person_add),
                label: const Text('Nouvel enseignant'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Rechercher par nom, email, matricule ou spécialité...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Effacer la recherche',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.badge_outlined,
                          size: 48,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _enseignants.isEmpty
                              ? 'Aucun enseignant enregistré.'
                              : 'Aucun enseignant trouvé pour Â« $_searchQuery Â».',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    child: ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(right: 12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final ens = filtered[index];
                        final isActif = ens.statut == 'Actif';
                        return Card(
                          elevation: 1,
                          child: ListTile(
                            onTap: () => _consultEnseignant(ens),
                            leading: CircleAvatar(
                              child: Text(
                                ens.nomComplet.isNotEmpty
                                    ? ens.nomComplet[0].toUpperCase()
                                    : 'E',
                              ),
                            ),
                            title: Text(
                              '${ens.nomComplet} (${ens.id})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${ens.specialite} â€¢ ${ens.email}',
                            ),
                            trailing: Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Chip(
                                  label: Text(ens.statut),
                                  backgroundColor: isActif
                                      ? Colors.green.withValues(alpha: 0.15)
                                      : Colors.orange.withValues(alpha: 0.15),
                                ),
                                IconButton(
                                  tooltip: 'Consulter la fiche',
                                  icon: const Icon(Icons.visibility_outlined),
                                  onPressed: () => _consultEnseignant(ens),
                                ),
                                IconButton(
                                  tooltip: 'Modifier',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      _openEnseignantForm(existing: ens),
                                ),
                                IconButton(
                                  tooltip: 'Supprimer',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () =>
                                      _confirmAndDeleteEnseignant(ens),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
