import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';

/// Quiz d'une leçon. En ligne : correction immédiate côté serveur.
/// Hors ligne : les réponses ne peuvent pas être corrigées (les bonnes
/// réponses ne sont jamais stockées sur l'appareil), l'utilisateur est
/// informé et invité à se reconnecter.
class QuizScreen extends StatefulWidget {
  final Lesson lesson;
  const QuizScreen({super.key, required this.lesson});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final Map<int, int> _answers = {};
  QuizCorrection? _correction;
  String? _message;
  bool _checking = false;

  Future<void> _check() async {
    if (_answers.length < widget.lesson.quiz.length) {
      setState(() => _message = 'Réponds à toutes les questions avant de valider.');
      return;
    }
    setState(() {
      _checking = true;
      _message = null;
      _correction = null;
    });
    final answerKey = {for (final q in widget.lesson.quiz) q.id: q};
    try {
      final correction = await context.read<AppState>().correctQuiz(widget.lesson.id, _answers, answerKey: answerKey);
      setState(() => _correction = correction);
    } on ApiException catch (e) {
      setState(() => _message = e.message);
    } catch (_) {
      setState(() => _message = 'Correction impossible pour le moment.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < widget.lesson.quiz.length; i++)
          _QuestionCard(
            index: i + 1,
            question: widget.lesson.quiz[i],
            selected: _answers[widget.lesson.quiz[i].id],
            correction: _correction?.items
                .where((c) => c.questionId == widget.lesson.quiz[i].id)
                .firstOrNull,
            onSelected: (value) => setState(() {
              _answers[widget.lesson.quiz[i].id] = value;
              _correction = null;
            }),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _checking ? null : _check,
          icon: _checking
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.fact_check),
          label: const Text('Valider mes réponses'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0x3326C6DA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_message!),
          ),
        ],
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final int index;
  final QuizQuestion question;
  final int? selected;
  final QuizCorrectionItem? correction;
  final ValueChanged<int> onSelected;

  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selected,
    required this.correction,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final corrected = correction != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Question $index',
                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
                if (corrected) ...[
                  const Spacer(),
                  Icon(
                    correction!.passed ? Icons.check_circle : Icons.cancel,
                    size: 18,
                    color: correction!.passed ? const Color(0xFF00E5B0) : const Color(0xFFFFAB91),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(question.question, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            for (var i = 0; i < question.choices.length; i++)
              _ChoiceTile(
                label: question.choices[i],
                state: _tileState(i),
                onTap: corrected ? null : () => onSelected(i),
              ),
            if (corrected && correction!.explanation.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('💡 ${correction!.explanation}',
                  style: const TextStyle(fontSize: 13, color: Colors.white54)),
            ],
          ],
        ),
      ),
    );
  }

  _ChoiceState _tileState(int index) {
    if (correction != null) {
      if (index == correction!.correctIndex) return _ChoiceState.correct;
      if (index == correction!.chosen && !correction!.passed) return _ChoiceState.wrong;
      return _ChoiceState.neutral;
    }
    return selected == index ? _ChoiceState.selected : _ChoiceState.neutral;
  }
}

enum _ChoiceState { neutral, selected, correct, wrong }

class _ChoiceTile extends StatelessWidget {
  final String label;
  final _ChoiceState state;
  final VoidCallback? onTap;

  const _ChoiceTile({required this.label, required this.state, this.onTap});

  @override
  Widget build(BuildContext context) {
    Color? background;
    Color? border;
    Icon? icon;
    switch (state) {
      case _ChoiceState.selected:
        background = const Color(0x337C4DFF);
        border = const Color(0xFF7C4DFF);
        break;
      case _ChoiceState.correct:
        background = const Color(0x3300E5B0);
        border = const Color(0xFF00E5B0);
        icon = const Icon(Icons.check, size: 18, color: Color(0xFF00E5B0));
        break;
      case _ChoiceState.wrong:
        background = const Color(0x33FF7043);
        border = const Color(0xFFFFAB91);
        icon = const Icon(Icons.close, size: 18, color: Color(0xFFFFAB91));
        break;
      case _ChoiceState.neutral:
        break;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: background,
        border: border != null ? Border.all(color: border) : Border.all(color: Colors.white12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: icon,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
