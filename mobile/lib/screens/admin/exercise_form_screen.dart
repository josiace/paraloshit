import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';

/// Création / modification d'un exercice de code.
///
/// Les tests sont définis en JSON, un test par objet :
/// `{"name": "…", "input": "…", "expected_output": "…"}`
/// ou `{"name": "…", "assert_code": "assert ..."}`
class ExerciseFormScreen extends StatefulWidget {
  final int lessonId;
  final Exercise? exercise;
  const ExerciseFormScreen({super.key, required this.lessonId, this.exercise});

  @override
  State<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends State<ExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _statement;
  late final TextEditingController _starterCode;
  late final TextEditingController _points;
  late final TextEditingController _tests;
  bool _saving = false;
  String? _error;

  static const _testsExample = '''[
  {
    "name": "Cas simple",
    "input": "",
    "expected_output": "Bonjour"
  },
  {
    "name": "Test avec entrée",
    "input": "12\\n",
    "expected_output": "majeur"
  }
]''';

  @override
  void initState() {
    super.initState();
    final e = widget.exercise;
    _title = TextEditingController(text: e?.title ?? '');
    _statement = TextEditingController(text: e?.statement ?? '');
    _starterCode = TextEditingController(text: e?.starterCode ?? '');
    _points = TextEditingController(text: (e?.points ?? 10).toString());
    _tests = TextEditingController(
      text: e != null ? const JsonEncoder.withIndent('  ').convert(e.tests) : _testsExample,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _statement.dispose();
    _starterCode.dispose();
    _points.dispose();
    _tests.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    List<dynamic> tests;
    try {
      tests = jsonDecode(_tests.text) as List<dynamic>;
    } catch (_) {
      setState(() => _error = 'Le JSON des tests est invalide.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = {
      'lesson': widget.lessonId,
      'title': _title.text.trim(),
      'statement': _statement.text,
      'language': 'python',
      'starter_code': _starterCode.text,
      'points': int.tryParse(_points.text.trim()) ?? 10,
      'tests': tests,
    };
    try {
      final api = context.read<AppState>().api;
      if (widget.exercise == null) {
        await api.createExercise(payload);
      } else {
        await api.updateExercise(widget.exercise!.id, payload);
      }
      if (mounted) Navigator.pop(context);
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.exercise == null ? 'Nouvel exercice' : 'Modifier l\'exercice'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titre de l\'exercice'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _statement,
              decoration: const InputDecoration(
                labelText: 'Énoncé',
                alignLabelWithHint: true,
              ),
              maxLines: 5,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _starterCode,
              decoration: const InputDecoration(
                labelText: 'Code de départ (pré-rempli pour l\'étudiant)',
                alignLabelWithHint: true,
              ),
              maxLines: 6,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _points,
              decoration: const InputDecoration(labelText: 'Points'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tests,
              decoration: const InputDecoration(
                labelText: 'Tests (JSON)',
                alignLabelWithHint: true,
                helperText: '"input" + "expected_output" (stdin/stdout) ou "assert_code" (assert Python)',
              ),
              maxLines: 10,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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
              label: const Text('Enregistrer l\'exercice'),
            ),
          ],
        ),
      ),
    );
  }
}
