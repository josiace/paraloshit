import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';

class ExerciseScreen extends StatefulWidget {
  final Exercise exercise;
  const ExerciseScreen({super.key, required this.exercise});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late final TextEditingController _code;
  bool _submitting = false;
  SubmissionResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(text: widget.exercise.starterCode);
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await context.read<AppState>().submitCode(widget.exercise.id, _code.text);
      setState(() => _result = result);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Soumission impossible (hors ligne ?).');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    return Scaffold(
      appBar: AppBar(title: Text(exercise.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (exercise.statement.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C28),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(exercise.statement, style: const TextStyle(height: 1.5)),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Ton code (${exercise.language})', style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${exercise.points} points', style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _code,
              maxLines: 12,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: Color(0xFF00E5B0)),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(14),
                hintText: '# Écris ton code ici',
                hintStyle: TextStyle(color: Colors.white24),
              ),
              inputFormatters: [],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.play_arrow),
            label: const Text('Exécuter et corriger'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0x33FF7043),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_error!, style: const TextStyle(color: Color(0xFFFFAB91))),
            ),
          ],
          if (_result != null) ...[
            const SizedBox(height: 20),
            _ResultCard(result: _result!),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final SubmissionResult result;
  const _ResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: result.passed ? const Color(0x3300E5B0) : const Color(0x33FF7043),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(result.passed ? Icons.emoji_events : Icons.error_outline,
                  color: result.passed ? const Color(0xFF00E5B0) : const Color(0xFFFFAB91)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.passed
                      ? 'Bravo ! Tous les tests passent (+${result.xpGained} XP)'
                      : 'Certains tests échouent — persiste !',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final test in result.results)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    test.passed ? Icons.check_circle_outline : Icons.highlight_off,
                    size: 16,
                    color: test.passed ? const Color(0xFF00E5B0) : const Color(0xFFFFAB91),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(test.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        if (test.message.isNotEmpty)
                          Text(test.message,
                              style: const TextStyle(fontSize: 12, color: Colors.white54,
                                  fontFamily: 'monospace')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
