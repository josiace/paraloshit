import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import 'exercise_form_screen.dart';
import 'quiz_question_form_screen.dart';

/// Création / modification d'une leçon + gestion de ses exercices et questions.
class LessonFormScreen extends StatefulWidget {
  final int courseId;
  final Lesson? lesson;
  const LessonFormScreen({super.key, required this.courseId, this.lesson});

  @override
  State<LessonFormScreen> createState() => _LessonFormScreenState();
}

class _LessonFormScreenState extends State<LessonFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  late bool _published;
  bool _saving = false;
  String? _error;

  final List<Exercise> _exercises = [];
  final List<QuizQuestion> _questions = [];

  @override
  void initState() {
    super.initState();
    final l = widget.lesson;
    _title = TextEditingController(text: l?.title ?? '');
    _content = TextEditingController(text: l?.content ?? '');
    _published = l?.isPublished ?? false;
    _exercises.addAll(l?.exercises ?? []);
    _questions.addAll(l?.quiz ?? []);
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = {
      'course': widget.courseId,
      'title': _title.text.trim(),
      'content': _content.text,
      'is_published': _published,
    };
    try {
      final api = context.read<AppState>().api;
      Lesson saved;
      if (widget.lesson == null) {
        saved = await api.createLesson(payload);
      } else {
        saved = await api.updateLesson(widget.lesson!.id, payload);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Leçon enregistrée ✓')),
        );
        Navigator.pop(context, saved);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Enregistrement impossible (hors ligne ?).');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.lesson == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'Nouvelle leçon' : 'Modifier la leçon')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titre de la leçon'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _content,
              decoration: const InputDecoration(
                labelText: 'Contenu (markdown)',
                alignLabelWithHint: true,
                helperText: 'Titres avec #, code avec ```, listes avec -, **gras**, *italique*…',
              ),
              maxLines: 14,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Publiée'),
              subtitle: const Text('Visible par les étudiants'),
              value: _published,
              onChanged: (v) => setState(() => _published = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: const Text('Enregistrer la leçon'),
            ),
            if (!isNew) ...[
              const SizedBox(height: 28),
              const Text('Exercices', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final ex in _exercises)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.terminal),
                    title: Text(ex.title),
                    subtitle: Text('${ex.points} pts · ${ex.tests.length} test(s)'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () => _deleteExercise(ex),
                    ),
                    onTap: () => _editExercise(ex),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _addExercise,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un exercice'),
              ),
              const SizedBox(height: 24),
              const Text('Questions de quiz', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final q in _questions)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.quiz_outlined),
                    title: Text(q.question, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${q.choices.length} choix'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () => _deleteQuestion(q),
                    ),
                    onTap: () => _editQuestion(q),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _addQuestion,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une question'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _addExercise() async {
    final result = await Navigator.of(context).push<Exercise>(
      MaterialPageRoute(builder: (_) => ExerciseFormScreen(lessonId: widget.lesson!.id)),
    );
    if (result != null) setState(() => _exercises.add(result));
  }

  Future<void> _editExercise(Exercise exercise) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExerciseFormScreen(lessonId: widget.lesson!.id, exercise: exercise),
      ),
    );
  }

  Future<void> _deleteExercise(Exercise exercise) async {
    final ok = await _confirm('Supprimer cet exercice ?');
    if (!ok) return;
    try {
      await context.read<AppState>().api.deleteExercise(exercise.id);
      setState(() => _exercises.remove(exercise));
    } on ApiException catch (e) {
      _showError(e.message);
    }
  }

  Future<void> _addQuestion() async {
    final result = await Navigator.of(context).push<QuizQuestion>(
      MaterialPageRoute(builder: (_) => QuizQuestionFormScreen(lessonId: widget.lesson!.id)),
    );
    if (result != null) setState(() => _questions.add(result));
  }

  Future<void> _editQuestion(QuizQuestion question) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizQuestionFormScreen(lessonId: widget.lesson!.id, question: question),
      ),
    );
  }

  Future<void> _deleteQuestion(QuizQuestion question) async {
    final ok = await _confirm('Supprimer cette question ?');
    if (!ok) return;
    try {
      await context.read<AppState>().api.deleteQuizQuestion(question.id);
      setState(() => _questions.remove(question));
    } on ApiException catch (e) {
      _showError(e.message);
    }
  }

  Future<bool> _confirm(String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    return ok ?? false;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
