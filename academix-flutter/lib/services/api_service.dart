import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/models.dart';
import 'session_storage.dart';

/// Erreur dont le message peut être affiché tel quel à l'utilisateur.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Seul endroit de l'application qui communique avec l'API.
/// Il ajoute le jeton de connexion à chaque requête et traduit les erreurs.
class ApiService {
  ApiService({
    this.storage = const SecureSessionStorage(),
    http.Client? client,
  }) : _client = client ?? http.Client();

  static const _tokenKey = 'token';
  static const _urlKey = 'api_url';
  static const _timeout = Duration(seconds: 15);

  final SessionStorage storage;
  final http.Client _client;

  String baseUrl = defaultApiUrl;
  String? _token;

  /// Appelée quand le serveur refuse le jeton, pour revenir à la connexion.
  void Function()? onSessionExpired;

  // ---------------------------------------------------------------- Session

  /// Au démarrage : retrouve l'adresse du serveur et la session précédente.
  Future<AppUser?> restoreSession() async {
    baseUrl = await storage.read(_urlKey) ?? defaultApiUrl;
    _token = await storage.read(_tokenKey);
    if (_token == null) return null;
    try {
      return AppUser.fromJson((await _send('GET', '/auth/me'))['user'] as Json);
    } on ApiException {
      return null;
    }
  }

  Future<void> setBaseUrl(String url) async {
    baseUrl = url;
    await storage.write(_urlKey, url);
  }

  /// [email] peut aussi contenir le matricule d'un étudiant.
  Future<AppUser> login(String email, String password) async {
    final data = await _send(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    _token = data['token'] as String;
    await storage.write(_tokenKey, _token);
    return AppUser.fromJson(data['user'] as Json);
  }

  Future<void> logout() async {
    _token = null;
    await storage.write(_tokenKey, null);
  }

  // --------------------------------------------------------------- Données

  Future<List<Student>> students() => _list('/students', Student.fromJson);
  Future<List<Teacher>> teachers() => _list('/teachers', Teacher.fromJson);
  Future<List<Course>> courses() => _list('/courses', Course.fromJson);
  Future<List<Account>> accounts() => _list('/users', Account.fromJson);

  Future<void> saveStudent(Json data, {int? id}) => _save('/students', data, id);
  Future<void> saveTeacher(Json data, {int? id}) => _save('/teachers', data, id);
  Future<void> saveCourse(Json data, {int? id}) => _save('/courses', data, id);
  Future<void> saveAccount(Json data, {int? id}) => _save('/users', data, id);

  Future<void> deleteStudent(int id) => _send('DELETE', '/students/$id');
  Future<void> deleteTeacher(int id) => _send('DELETE', '/teachers/$id');
  Future<void> deleteCourse(int id) => _send('DELETE', '/courses/$id');
  Future<void> deleteAccount(int id) => _send('DELETE', '/users/$id');
  Future<void> deleteGrade(int id) => _send('DELETE', '/grades/$id');

  Future<List<GradeEntry>> courseGrades(int courseId) async {
    final data = await _send('GET', '/courses/$courseId/grades');
    return (data['students_grades'] as List)
        .map((item) => GradeEntry.fromJson(item as Json))
        .toList();
  }

  Future<void> saveGrade({
    required int studentId,
    required int courseId,
    required double cc,
    required double exam,
  }) =>
      _send(
        'POST',
        '/grades',
        body: {
          'student_id': studentId,
          'course_id': courseId,
          'cc_score': cc,
          'exam_score': exam,
        },
      );

  Future<Bulletin> bulletin(int studentId) async =>
      Bulletin.fromJson(await _send('GET', '/bulletins/$studentId') as Json);

  Future<Stats> stats({String? promotion}) async => Stats.fromJson(
        await _send(
          'GET',
          '/stats',
          query: promotion == null ? null : {'promotion': promotion},
        ) as Json,
      );

  // --------------------------------------------------------------- Interne

  Future<List<T>> _list<T>(String path, T Function(Json) fromJson) async =>
      ((await _send('GET', path)) as List)
          .map((item) => fromJson(item as Json))
          .toList();

  /// Sans [id] on crée (POST), avec [id] on modifie (PUT).
  Future<void> _save(String path, Json data, int? id) => id == null
      ? _send('POST', path, body: data)
      : _send('PUT', '$path/$id', body: data);

  Future<dynamic> _send(
    String method,
    String path, {
    Json? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$baseUrl/api$path').replace(queryParameters: query);
    final request = http.Request(method, uri);
    request.headers['Content-Type'] = 'application/json';
    final sentToken = _token;
    if (sentToken != null) {
      request.headers['Authorization'] = 'Bearer $sentToken';
    }
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    dynamic data;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(_timeout),
      ).timeout(_timeout);
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      throw const ApiException(
        'Serveur injoignable. Vérifiez le réseau et l\'adresse du serveur.',
      );
    } on FormatException {
      throw const ApiException('Réponse inattendue du serveur.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    if (response.statusCode == 401 && sentToken != null && path != '/auth/login') {
      await logout();
      onSessionExpired?.call();
    }
    final message = data is Map ? data['error'] : null;
    throw ApiException(
      message is String ? message : 'Erreur ${response.statusCode}',
    );
  }
}
