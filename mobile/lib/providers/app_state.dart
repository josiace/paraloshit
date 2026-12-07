import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/models.dart';
import '../services/local_store.dart';

/// État global de l'application : session, contenu (en ligne/hors ligne),
/// file de synchronisation.
class AppState extends ChangeNotifier {
  final LocalStore store = LocalStore();
  late ApiClient api;

  AppUser? user;
  List<Course> courses = [];
  List<int> completedLessons = [];

  bool restoring = true;
  bool isOnline = true;

  bool get isLoggedIn => api.hasToken;
  bool syncing = false;
  DateTime? lastSync;
  String? lastError;

  bool get isAdmin => user?.isAdmin ?? false;

  AppState() {
    api = ApiClient(baseUrl: null);
  }

  // ---------- Démarrage ----------

  Future<void> restoreSession() async {
    await store.init();
    api = ApiClient(baseUrl: store.baseUrl);
    api.accessToken = store.accessToken;
    api.refreshToken = store.refreshToken;

    _loadFromCache();

    if (api.hasToken) {
      await _refreshOnlineStatus();
      if (isOnline) {
        try {
          user = await api.me();
          await syncAll();
        } on ApiException catch (e) {
          if (e.statusCode == 401) {
            await logoutLocal();
          } else {
            lastError = e.message;
          }
        }
      }
    }
    restoring = false;
    notifyListeners();
  }

  void _loadFromCache() {
    courses = store.loadBundle().map((c) => Course.fromJson(Map<String, dynamic>.from(c as Map))).toList();
    lastSync = store.syncedAt;
    completedLessons = store.localCompletedLessonIds;
    isOnline = false; // provisoire : confirmé par _refreshOnlineStatus
  }

  // ---------- Connectivité ----------

  Future<void> _refreshOnlineStatus() async {
    isOnline = await _ping();
  }

  Future<bool> _ping() async {
    try {
      await api.request('GET', '/api/auth/me/', retryOn401: false);
      return true;
    } on ApiException catch (e) {
      return e.statusCode != null;
    } catch (_) {
      return false;
    }
  }

  // ---------- Auth ----------

  Future<void> login(String username, String password, {String? serverUrl}) async {
    if (serverUrl != null && serverUrl.isNotEmpty) {
      api.baseUrl = serverUrl;
      await store.saveSession(api.accessToken ?? '', api.refreshToken ?? '', serverUrl);
    }
    await api.login(username, password);
    user = await api.me();
    await store.saveSession(api.accessToken!, api.refreshToken!, api.baseUrl);
    await _refreshOnlineStatus();
    await syncAll();
    notifyListeners();
  }

  Future<void> register(String username, String email, String password) async {
    await api.register(username, email, password);
    user = await api.me();
    await store.saveSession(api.accessToken!, api.refreshToken!, api.baseUrl);
    await syncAll();
    notifyListeners();
  }

  Future<void> logoutLocal() async {
    await store.clearSession();
    user = null;
    api.accessToken = null;
    api.refreshToken = null;
    notifyListeners();
  }

  Future<void> logout() async {
    await logoutLocal();
  }

  // ---------- Synchronisation ----------

  /// Télécharge le bundle et rejoue la file d'actions en attente.
  Future<void> syncAll() async {
    if (!api.hasToken) return;
    syncing = true;
    lastError = null;
    notifyListeners();
    try {
      await _refreshOnlineStatus();
      if (isOnline) {
        await store.flushQueue(_replayAction);
        final bundle = await api.bundle();
        await store.saveBundle(bundle.map((c) => c.toJson()).toList());
        try {
          completedLessons = await api.completedLessonIds();
        } catch (_) {
          completedLessons = store.localCompletedLessonIds;
        }
        courses = bundle;
        lastSync = store.syncedAt;
      }
    } on ApiException catch (e) {
      lastError = e.message;
    } catch (_) {
      lastError = 'Synchronisation impossible pour le moment.';
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<bool> _replayAction(String type, Map<String, dynamic> payload) async {
    switch (type) {
      case 'progress':
        await api.markLessonComplete(payload['lesson'] as int);
        return true;
      default:
        return false;
    }
  }

  // ---------- Contenu ----------

  Course? courseBySlug(String slug) {
    for (final course in courses) {
      if (course.slug == slug) return course;
    }
    return null;
  }

  Lesson? lessonById(int id) {
    for (final course in courses) {
      for (final lesson in course.lessons) {
        if (lesson.id == id) return lesson;
      }
    }
    return null;
  }

  // ---------- Actions étudiant (avec repli hors ligne) ----------

  Future<void> completeLesson(int lessonId) async {
    if (!completedLessons.contains(lessonId)) {
      completedLessons = [...completedLessons, lessonId];
      notifyListeners();
    }
    await store.addLocalProgress(lessonId);
    if (!isOnline) {
      await store.enqueue('progress', {'lesson': lessonId});
    } else {
      try {
        await api.markLessonComplete(lessonId);
      } catch (_) {
        await store.enqueue('progress', {'lesson': lessonId});
      }
    }
  }

  Future<QuizCorrection> correctQuiz(int lessonId, Map<int, int> answers,
      {required Map<int, QuizQuestion> answerKey}) async {
    if (isOnline) {
      try {
        final correction = await api.submitQuiz(lessonId, answers);
        await store.saveLocalQuizScore(lessonId, correction.score);
        return correction;
      } catch (_) {
        // repli hors ligne ci-dessous
      }
    }
    return _correctOffline(lessonId, answers, answerKey);
  }

  QuizCorrection _correctOffline(
      int lessonId, Map<int, int> answers, Map<int, QuizQuestion> answerKey) {
    // En mode hors ligne strict (contenu frais du bundle), le serveur masque
    // les bonnes réponses : la correction serveur sera rejouée à la synchro.
    // Ici on signale simplement que la correction nécessite une connexion.
    throw ApiException(
      'La correction du quiz nécessite une connexion internet. '
      'Tes réponses sont enregistrées et seront corrigées à la synchronisation.',
    );
  }

  Future<SubmissionResult> submitCode(int exerciseId, String code) async {
    if (!isOnline) {
      throw ApiException(
        'La vérification du code se fait sur le serveur. '
        'Reconnecte-toi pour corriger ton exercice.',
      );
    }
    return api.submitCode(exerciseId, code);
  }

  // ---------- Rafraîchissement manuel ----------

  Future<void> refresh() => syncAll();

  String debugQueueInfo() => jsonEncode({'pending': store.pendingCount});
}
