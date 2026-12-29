import 'dart:convert';

import 'package:academix_flutter/bulletin_pdf_service.dart';
import 'package:academix_flutter/config/api_config.dart';
import 'package:academix_flutter/main.dart';
import 'package:academix_flutter/models/models.dart';
import 'package:academix_flutter/services/api_service.dart';
import 'package:academix_flutter/services/session_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryStorage implements SessionStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

const _course = {
  'id': 1, 'code': 'INF-301', 'title': 'Génie Logiciel',
  'promotion': 'L3 Informatique', 'credits': 6, 'cc_weight': 0.4,
  'exam_weight': 0.6, 'teacher_id': 1, 'teacher_name': 'Dr. Marc Kazadi',
};
const _student = {
  'id': 1, 'matricule': 'ETU-1', 'full_name': 'Claire Mukendi',
  'promotion': 'L3 Informatique', 'email': null,
};
Json _bulletin({bool complete = true}) => {
      'student': _student,
      'courses': [
        {
          'code': 'INF-301', 'title': 'Génie Logiciel', 'credits': 6,
          'status': complete ? 'Validé' : 'En attente',
          'cc_score': complete ? 16 : null, 'exam_score': complete ? 15 : null,
          'course_average': complete ? 15.4 : null,
        },
      ],
      'summary': {
        'complete': complete,
        'decision': complete ? 'Admis' : 'Incomplet',
        'general_average': complete ? 15.4 : null,
        'mention': complete ? 'Distinction' : null,
      },
    };

/// Fausse API : répond comme le vrai serveur et enregistre les requêtes reçues.
class _FakeServer {
  _FakeServer(this.role);

  final String role;
  final requests = <http.Request>[];
  bool expired = false;

  ApiService get api => ApiService(
        storage: _MemoryStorage(),
        client: MockClient((request) async {
          requests.add(request);
          final (status, body) = _answer(request);
          return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
        }),
      );

  (int, Object) _answer(http.Request request) {
    final path = request.url.path;
    if (path == '/api/auth/login') {
      if (jsonDecode(request.body)['password'] != 'bon') {
        return (401, {'error': 'Identifiant ou mot de passe incorrect'});
      }
      return (200, {
        'token': 'jeton',
        'user': {'name': 'Test', 'email': 't@t.cd', 'role': role, 'student_id': 1},
      });
    }
    if (expired || request.headers['Authorization'] != 'Bearer jeton') {
      return (401, {'error': 'Session expirée ou invalide'});
    }
    if (request.method != 'GET') return (200, <String, dynamic>{});
    return (200, switch (path) {
      '/api/stats' => {
          'promotions': ['L3 Informatique'], 'totalEtudiants': 2,
          'totalCours': 1, 'moyenneClasse': 13.2, 'tauxReussite': 100,
          'top5': [{'matricule': 'ETU-1', 'nom': 'Claire Mukendi', 'moyenne': 15.4}],
          'chartItems': [{'matricule': 'ETU-1', 'nom': 'Claire Mukendi', 'moyenne': 15.4}],
        },
      '/api/students' => [
          _student,
          {..._student, 'id': 2, 'matricule': 'ETU-2', 'full_name': 'David Kabamba', 'promotion': 'L2 Gestion'},
        ],
      '/api/courses' => [_course],
      '/api/teachers' => [
          {'id': 1, 'full_name': 'Dr. Marc Kazadi', 'specialty': 'Génie Logiciel', 'phone': null},
        ],
      '/api/users' => [
          {'id': 1, 'name': 'Admin', 'email': 'admin@t.cd', 'role': 'admin', 'student_id': null, 'teacher_id': null},
          {'id': 3, 'name': 'Claire', 'email': 'claire@t.cd', 'role': 'student', 'student_id': 1, 'teacher_id': null},
        ],
      '/api/courses/1/grades' => {
          'course': _course,
          'students_grades': [
            {'student_id': 1, 'matricule': 'ETU-1', 'full_name': 'Claire Mukendi',
             'grade_id': null, 'cc_score': null, 'exam_score': null},
          ],
        },
      '/api/bulletins/1' => _bulletin(),
      _ => throw StateError('Route non prévue : $path'),
    });
  }
}

/// Ouvre l'application sur un petit téléphone (360 x 640) : tout débordement
/// d'affichage fait échouer le test.
Future<_FakeServer> _open(WidgetTester tester, String role, {String password = 'bon'}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = _FakeServer(role);
  await tester.pumpWidget(AcademixApp(api: server.api));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 't@t.cd');
  await tester.enterText(find.byType(TextField).last, password);
  await tester.ensureVisible(find.text('Se connecter'));
  await tester.tap(find.text('Se connecter'));
  await tester.pumpAndSettle();
  return server;
}

Future<void> _goTo(WidgetTester tester, String section) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  final target = find.descendant(
    of: find.byType(NavigationDrawer),
    matching: find.text(section),
  );
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('un mauvais mot de passe affiche l\'erreur de l\'API', (tester) async {
    await _open(tester, 'admin', password: 'faux');
    expect(find.text('Identifiant ou mot de passe incorrect'), findsOneWidget);
  });

  const menus = {
    'admin': ['Tableau de bord', 'Étudiants', 'Cours', 'Enseignants', 'Saisie des notes', 'Bulletins', 'Utilisateurs'],
    'teacher': ['Tableau de bord', 'Saisie des notes', 'Étudiants', 'Cours'],
    'student': ['Mon bulletin', 'Cours', 'Simulateur'],
  };
  for (final MapEntry(key: role, value: sections) in menus.entries) {
    testWidgets('$role : menu correct et tous les écrans s\'ouvrent', (tester) async {
      await _open(tester, role);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDrawerDestination), findsNWidgets(sections.length));
      await tester.tapAt(const Offset(355, 300));
      await tester.pumpAndSettle();
      for (final section in sections) {
        await _goTo(tester, section);
        expect(find.widgetWithText(AppBar, section), findsOneWidget);
      }
    });
  }

  testWidgets('recherche et filtre des étudiants', (tester) async {
    await _open(tester, 'admin');
    await _goTo(tester, 'Étudiants');
    expect(find.text('2 résultat(s)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'david');
    await tester.pumpAndSettle();
    expect(find.text('1 résultat(s)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toutes les promotions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('L3 Informatique').last);
    await tester.pumpAndSettle();
    expect(find.text('1 résultat(s)'), findsOneWidget);
    expect(find.text('Claire Mukendi'), findsOneWidget);
  });

  testWidgets('seul l\'administrateur peut modifier', (tester) async {
    await _open(tester, 'teacher');
    await _goTo(tester, 'Étudiants');
    expect(find.text('Ajouter'), findsNothing);
    expect(find.byTooltip('Actions'), findsNothing);
  });

  testWidgets('modifier un cours envoie la requête à l\'API', (tester) async {
    final server = await _open(tester, 'admin');
    await _goTo(tester, 'Cours');
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Intitulé *'), 'Nouveau');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final put = server.requests.singleWhere((r) => r.method == 'PUT');
    expect(put.url.path, '/api/courses/1');
    expect(jsonDecode(put.body), containsPair('title', 'Nouveau'));
    expect(jsonDecode(put.body), containsPair('teacher_id', 1));
  });

  testWidgets('supprimer demande une confirmation', (tester) async {
    final server = await _open(tester, 'admin');
    await _goTo(tester, 'Enseignants');
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(server.requests.where((r) => r.method == 'DELETE'), isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(server.requests.where((r) => r.method == 'DELETE'), hasLength(1));
  });

  testWidgets('créer un compte étudiant relié à une fiche libre', (tester) async {
    final server = await _open(tester, 'admin');
    await _goTo(tester, 'Utilisateurs');
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nom *'), 'David');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email *'), 'd@t.cd');
    final password = find.widgetWithText(TextFormField, 'Mot de passe *');
    await tester.enterText(password, 'court');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('8 caractères minimum'), findsOneWidget);
    await tester.enterText(password, 'assez-long');

    await tester.ensureVisible(find.text('Aucune'));
    await tester.tap(find.text('Aucune'));
    await tester.pumpAndSettle();
    // La fiche de Claire est déjà liée à son compte.
    expect(find.text('Claire Mukendi (ETU-1)'), findsNothing);
    await tester.tap(find.text('David Kabamba (ETU-2)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    final post = server.requests.singleWhere((r) => r.method == 'POST' && r.url.path == '/api/users');
    expect(jsonDecode(post.body), {
      'name': 'David', 'email': 'd@t.cd', 'role': 'student',
      'password': 'assez-long', 'student_id': 2,
    });
  });

  testWidgets('modifier un compte garde le mot de passe et la fiche', (tester) async {
    final server = await _open(tester, 'admin');
    await _goTo(tester, 'Utilisateurs');
    await tester.tap(find.byTooltip('Actions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final put = server.requests.singleWhere((r) => r.method == 'PUT');
    expect(put.url.path, '/api/users/3');
    expect(jsonDecode(put.body), isNot(contains('password')));
    expect(jsonDecode(put.body), containsPair('student_id', 1));
  });

  testWidgets('le simulateur applique la pondération du cours', (tester) async {
    await _open(tester, 'student');
    await _goTo(tester, 'Simulateur');
    await tester.enterText(find.widgetWithText(TextField, 'Note CC / 20'), '15');
    await tester.enterText(find.widgetWithText(TextField, 'Note Examen / 20'), '12,5');
    await tester.pump();
    expect(find.text('13.50 / 20'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Note CC / 20'), '21');
    await tester.pump();
    expect(find.text('Note entre 0 et 20'), findsOneWidget);
  });

  testWidgets('la connexion s\'affiche aussi sur grand écran', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AcademixApp(api: _FakeServer('admin').api));
    await tester.pumpAndSettle();
    expect(find.text('Statistiques'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });

  testWidgets('saisie d\'une note : bornes, virgule et envoi', (tester) async {
    final server = await _open(tester, 'teacher');
    await _goTo(tester, 'Saisie des notes');
    await tester.enterText(find.widgetWithText(TextField, 'CC / 20'), '25');
    await tester.enterText(find.widgetWithText(TextField, 'Examen / 20'), '15');
    await tester.tap(find.byTooltip('Enregistrer la note'));
    await tester.pump();
    expect(find.text('Entrez deux notes entre 0 et 20.'), findsOneWidget);
    expect(server.requests.where((r) => r.method == 'POST' && r.url.path == '/api/grades'), isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'CC / 20'), '12,5');
    await tester.pump();
    expect(find.textContaining('Moyenne 14.00'), findsOneWidget);
    await tester.tap(find.byTooltip('Enregistrer la note'));
    await tester.pumpAndSettle();
    final post = server.requests.singleWhere((r) => r.url.path == '/api/grades');
    expect(jsonDecode(post.body)['cc_score'], 12.5);
  });

  testWidgets('une session expirée ramène à la connexion', (tester) async {
    final server = await _open(tester, 'admin');
    server.expired = true;
    await _goTo(tester, 'Cours');
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.textContaining('session a expiré'), findsOneWidget);
  });

  test('le PDF est généré, bulletin complet ou non', () async {
    for (final complete in [true, false]) {
      final bytes = await BulletinPdfService.build(
        Bulletin.fromJson(_bulletin(complete: complete)),
      );
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    }
  });

  test('l\'adresse du serveur est nettoyée ou refusée', () {
    expect(normalizeApiUrl('192.168.1.20:3000'), 'http://192.168.1.20:3000');
    expect(normalizeApiUrl('https://api.ex.cd/'), 'https://api.ex.cd');
    expect(normalizeApiUrl('ftp://x'), isNull);
    expect(normalizeApiUrl('  '), isNull);
  });
}
