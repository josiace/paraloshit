import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Client HTTP de l'API Django (JWT).
class ApiClient {
  static const defaultBaseUrl = 'http://10.0.2.2:8000';

  String baseUrl;
  String? accessToken;
  String? refreshToken;

  final http.Client _http = http.Client();

  ApiClient({String? baseUrl, this.accessToken, this.refreshToken})
      : baseUrl = baseUrl ?? defaultBaseUrl;

  bool get hasToken => accessToken != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (accessToken != null) 'Authorization': 'Bearer $accessToken',
      };

  /// Appel générique avec reconnexion automatique sur token expiré (401).
  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool retryOn401 = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    late http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(_headers);
      if (body != null) request.body = jsonEncode(body);
      response = await http.Response.fromStream(await _http.send(request));
    } catch (_) {
      throw ApiException('Impossible de joindre le serveur. Vérifie ta connexion.');
    }

    if (response.statusCode == 401 && retryOn401 && refreshToken != null) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        return request(method, path, body: body, retryOn401: false);
      }
    }

    final decoded = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 400) {
      throw ApiException(
        _errorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<bool> _refreshToken() async {
    try {
      final response = await _http.post(
        Uri.parse('$baseUrl/api/auth/refresh/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': refreshToken}),
      );
      if (response.statusCode == 200) {
        accessToken = jsonDecode(response.body)['access'] as String;
        return true;
      }
    } catch (_) {}
    return false;
  }

  String _errorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map) {
      final detail = decoded['detail'];
      if (detail != null) return detail.toString();
      final first = decoded.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
      if (first != null) return first.toString();
    }
    return 'Erreur $statusCode';
  }

  // ---------- Auth ----------

  Future<void> login(String username, String password) async {
    final data = await request('POST', '/api/auth/login/',
        body: {'username': username, 'password': password});
    accessToken = data['access'] as String;
    refreshToken = data['refresh'] as String;
  }

  Future<void> register(String username, String email, String password) async {
    await request('POST', '/api/auth/register/',
        body: {'username': username, 'email': email, 'password': password});
    await login(username, password);
  }

  Future<AppUser> me() async {
    final data = await request('GET', '/api/auth/me/');
    return AppUser.fromJson(data as Map<String, dynamic>);
  }

  // ---------- Contenu ----------

  Future<List<Course>> courses() async {
    final data = await request('GET', '/api/courses/');
    return (data as List).map((c) => Course.fromJson(c)).toList();
  }

  /// Bundle complet du contenu publié : une seule requête pour le cache hors ligne.
  Future<List<Course>> bundle() async {
    final data = await request('GET', '/api/courses/bundle/');
    return (data['courses'] as List)
        .map((c) => Course.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  Future<List<Lesson>> lessons({int? courseId}) async {
    final query = courseId != null ? '?course=$courseId' : '';
    final data = await request('GET', '/api/lessons/$query');
    return (data as List).map((l) => Lesson.fromJson(l)).toList();
  }

  Future<List<Exercise>> exercises({int? lessonId}) async {
    final query = lessonId != null ? '?lesson=$lessonId' : '';
    final data = await request('GET', '/api/exercises/$query');
    return (data as List).map((e) => Exercise.fromJson(e)).toList();
  }

  // ---------- Soumissions / progression ----------

  Future<SubmissionResult> submitCode(int exerciseId, String code) async {
    final data = await request('POST', '/api/exercises/$exerciseId/submit/',
        body: {'code': code});
    return SubmissionResult.fromJson(data as Map<String, dynamic>);
  }

  Future<QuizCorrection> submitQuiz(int lessonId, Map<int, int> answers) async {
    final data = await request('POST', '/api/lessons/$lessonId/quiz/submit/',
        body: {
          'answers': answers.map((k, v) => MapEntry(k.toString(), v)),
        });
    return QuizCorrection.fromJson(data as Map<String, dynamic>);
  }

  Future<void> markLessonComplete(int lessonId) async {
    await request('POST', '/api/progress/', body: {'lesson': lessonId});
  }

  Future<List<int>> completedLessonIds() async {
    final data = await request('GET', '/api/progress/');
    return (data as List).map((p) => p['lesson'] as int).toList();
  }

  // ---------- Admin ----------

  Future<Course> createCourse(Map<String, dynamic> payload) async {
    final data = await request('POST', '/api/courses/', body: payload);
    return Course.fromJson(data as Map<String, dynamic>);
  }

  Future<Course> updateCourse(int id, Map<String, dynamic> payload) async {
    final data = await request('PATCH', '/api/courses/$id/', body: payload);
    return Course.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteCourse(int id) async {
    await request('DELETE', '/api/courses/$id/');
  }

  Future<Lesson> createLesson(Map<String, dynamic> payload) async {
    final data = await request('POST', '/api/lessons/', body: payload);
    return Lesson.fromJson(data as Map<String, dynamic>);
  }

  Future<Lesson> updateLesson(int id, Map<String, dynamic> payload) async {
    final data = await request('PATCH', '/api/lessons/$id/', body: payload);
    return Lesson.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteLesson(int id) async {
    await request('DELETE', '/api/lessons/$id/');
  }

  Future<Exercise> createExercise(Map<String, dynamic> payload) async {
    final data = await request('POST', '/api/exercises/', body: payload);
    return Exercise.fromJson(data as Map<String, dynamic>);
  }

  Future<Exercise> updateExercise(int id, Map<String, dynamic> payload) async {
    final data = await request('PATCH', '/api/exercises/$id/', body: payload);
    return Exercise.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteExercise(int id) async {
    await request('DELETE', '/api/exercises/$id/');
  }

  Future<QuizQuestion> createQuizQuestion(Map<String, dynamic> payload) async {
    final data = await request('POST', '/api/quiz-questions/', body: payload);
    return QuizQuestion.fromJson(data as Map<String, dynamic>);
  }

  Future<QuizQuestion> updateQuizQuestion(int id, Map<String, dynamic> payload) async {
    final data = await request('PATCH', '/api/quiz-questions/$id/', body: payload);
    return QuizQuestion.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteQuizQuestion(int id) async {
    await request('DELETE', '/api/quiz-questions/$id/');
  }
}
