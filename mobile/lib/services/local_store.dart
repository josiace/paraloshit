import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persistance locale : session, cache du contenu, file de synchronisation.
///
/// Fonctionnement hors ligne :
/// 1. quand l'app est en ligne, le "bundle" complet (cours, leçons, quiz,
///    exercices) est téléchargé et stocké ici ;
/// 2. hors ligne, l'app lit ce cache : lecture, quiz, rédaction de code
///    fonctionnent normalement ;
/// 3. les actions qui exigent le serveur (soumettre un code, valider un quiz,
///    marquer une leçon terminée) sont mises en file et rejouées au retour
///    de la connexion.
class LocalStore {
  static const _kToken = 'access_token';
  static const _kRefresh = 'refresh_token';
  static const _kBaseUrl = 'base_url';
  static const _kBundle = 'content_bundle';
  static const _kSyncedAt = 'synced_at';
  static const _kPending = 'pending_queue';
  static const _kLocalProgress = 'local_progress';
  static const _kLocalQuiz = 'local_quiz_results';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ---------- Session ----------

  String? get accessToken => _prefs.getString(_kToken);
  String? get refreshToken => _prefs.getString(_kRefresh);
  String get baseUrl => _prefs.getString(_kBaseUrl) ?? 'http://10.0.2.2:8000';

  Future<void> saveSession(String access, String refresh, String baseUrl) async {
    await _prefs.setString(_kToken, access);
    await _prefs.setString(_kRefresh, refresh);
    await _prefs.setString(_kBaseUrl, baseUrl);
  }

  Future<void> saveTokens(String access, String refresh) async {
    await _prefs.setString(_kToken, access);
    await _prefs.setString(_kRefresh, refresh);
  }

  Future<void> clearSession() async {
    await _prefs.remove(_kToken);
    await _prefs.remove(_kRefresh);
  }

  // ---------- Cache de contenu ----------

  DateTime? get syncedAt {
    final ms = _prefs.getInt(_kSyncedAt);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  Future<void> saveBundle(List<dynamic> courses) async {
    await _prefs.setString(_kBundle, jsonEncode(courses));
    await _prefs.setInt(_kSyncedAt, DateTime.now().millisecondsSinceEpoch);
  }

  List<dynamic> loadBundle() {
    final raw = _prefs.getString(_kBundle);
    if (raw == null) return [];
    return jsonDecode(raw) as List<dynamic>;
  }

  // ---------- File d'attente (actions faites hors ligne) ----------

  List<Map<String, dynamic>> _loadQueue() {
    final raw = _prefs.getString(_kPending);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> _saveQueue(List<Map<String, dynamic>> queue) async {
    await _prefs.setString(_kPending, jsonEncode(queue));
  }

  int get pendingCount => _loadQueue().length;

  Future<void> enqueue(String type, Map<String, dynamic> payload) async {
    final queue = _loadQueue();
    queue.add({'type': type, 'payload': payload});
    await _saveQueue(queue);
  }

  /// Rejoue chaque action en attente. Renvoie le nombre d'actions synchronisées.
  Future<int> flushQueue(Future<bool> Function(String type, Map<String, dynamic>) handler) async {
    final queue = _loadQueue();
    final remaining = <Map<String, dynamic>>[];
    var synced = 0;
    for (final action in queue) {
      try {
        final ok = await handler(action['type'] as String,
            Map<String, dynamic>.from(action['payload'] as Map));
        if (ok) {
          synced++;
          continue;
        }
      } catch (_) {}
      remaining.add(action);
    }
    await _saveQueue(remaining);
    return synced;
  }

  // ---------- Progression locale (hors ligne) ----------

  List<int> get localCompletedLessonIds {
    final raw = _prefs.getStringList(_kLocalProgress) ?? [];
    return raw.map(int.parse).toList();
  }

  Future<void> addLocalProgress(int lessonId) async {
    final ids = localCompletedLessonIds;
    if (!ids.contains(lessonId)) {
      ids.add(lessonId);
      await _prefs.setStringList(_kLocalProgress, ids.map((i) => i.toString()).toList());
    }
  }

  // ---------- Résultats de quiz locaux (hors ligne) ----------

  Map<String, int> get localQuizScores {
    final raw = _prefs.getString(_kLocalQuiz);
    if (raw == null) return {};
    return Map<String, int>.from(jsonDecode(raw) as Map);
  }

  Future<void> saveLocalQuizScore(int lessonId, int score) async {
    final scores = localQuizScores;
    scores[lessonId.toString()] = score;
    await _prefs.setString(_kLocalQuiz, jsonEncode(scores));
  }
}
