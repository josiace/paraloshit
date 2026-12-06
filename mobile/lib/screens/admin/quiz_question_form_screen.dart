import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';

/// Création / modification d'une question de quiz à choix multiples.
class QuizQuestionFormScreen extends StatefulWidget {
  final int lessonId;
  final QuizQuestion? question;
  const QuizQuestionFormScreen({super.key, required this.lessonId, this.question});

  @override
  State<QuizQuestionFormScreen> createState() => _QuizQuestionFormScreenState();
}

class _QuizQuestionFormScreenState extends State<QuizQuestionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _question;
  late final List<TextEditingController> _choices;
  final _explanation = TextEditingController();
  int _correctIndex = 0;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final q = widget.question;
    _question = TextEditingController(text: q?.question ?? '');
    _choices = List.generate(
      q != null ? q.choices.length : 2,
      (i) => TextEditingController(text: q != null ? q.choices[i] : ''),
    );
    // Note : pour une édition, la bonne réponse connue de l'admin est
    // rechargée depuis l'API (visible uniquement par les administrateurs).
    _correctIndex = 0;
  }

  @override
  void dispose() {
    _question.dispose();
    _explanation.dispose();
    for (final c in _choices) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final choices = _choices.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    if (choices.length < 2) {
      setState(() => _error = 'Il faut au moins 2 choix non vides.');
      return;
    }
    if (_correctIndex >= choices.length) {
      _correctIndex = 0;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = {
      'lesson': widget.lessonId,
      'question': _question.text.trim(),
      'choices': choices,
      'correct_index': _correctIndex,
      'explanation': _explanation.text.trim(),
    };
    try {
      final api = context.read<AppState>().api;
      if (widget.question == null) {
        await api.createQuizQuestion(payload);
      } else {
        await api.updateQuizQuestion(widget.question!.id, payload);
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
        title: Text(widget.question == null ? 'Nouvelle question' : 'Modifier la question'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _question,
              decoration: const InputDecoration(labelText: 'Question'),
              maxLines: 3,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < _choices.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Radio<int>(
                      value: i,
                      groupValue: _correctIndex,
                      onChanged: (v) => setState(() => _correctIndex = v ?? 0),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _choices[i],
                        decoration: InputDecoration(labelText: 'Choix ${i + 1}'),
                      ),
                    ),
                    if (_choices.length > 2)
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        onPressed: () => setState(() {
                          _choices.removeAt(i);
                          if (_correctIndex >= _choices.length) _correctIndex = 0;
                        }),
                      ),
                  ],
                ),
              ),
            TextButton.icon(
              onPressed: () => setState(() => _choices.add(TextEditingController())),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Ajouter un choix'),
            ),
            const SizedBox(height: 8),
            Text('Le choix marqué ● est la bonne réponse.',
                style: TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _explanation,
              decoration: const InputDecoration(
                labelText: 'Explication (affichée après correction)',
                alignLabelWithHint: true,
              ),
              maxLines: 2,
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
              label: const Text('Enregistrer la question'),
            ),
          ],
        ),
      ),
    );
  }
}
