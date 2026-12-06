import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../quiz/quiz_screen.dart';
import '../exercise/exercise_screen.dart';

class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  const LessonScreen({super.key, required this.lesson});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lesson = state.lessonById(widget.lesson.id) ?? widget.lesson;
    final done = state.completedLessons.contains(lesson.id);

    return DefaultTabController(
      length: lesson.exercises.isEmpty ? 2 : 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lesson.title),
          actions: [
            done
                ? const Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: Icon(Icons.check_circle, color: Color(0xFF00E5B0)),
                  )
                : TextButton.icon(
                    onPressed: () async {
                      await state.completeLesson(lesson.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Leçon terminée ! 🎉')),
                        );
                      }
                    },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Terminé'),
                  ),
          ],
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Cours'),
              if (lesson.exercises.isNotEmpty) const Tab(text: 'Exercices'),
              const Tab(text: 'Quiz'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ContentTab(content: lesson.content),
            if (lesson.exercises.isNotEmpty)
              _ExercisesTab(lesson: lesson)
            else
              const SizedBox.shrink(),
            _QuizTab(lesson: lesson),
          ],
        ),
      ),
    );
  }
}

class _ContentTab extends StatelessWidget {
  final String content;
  const _ContentTab({required this.content});

  @override
  Widget build(BuildContext context) {
    if (content.trim().isEmpty) {
      return const Center(child: Text('Contenu à venir.', style: TextStyle(color: Colors.white38)));
    }
    return Markdown(
      data: content,
      padding: const EdgeInsets.all(16),
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        h1: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
        h2: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        codeblockDecoration: BoxDecoration(
          color: const Color(0xFF0D0D14),
          borderRadius: BorderRadius.circular(12),
        ),
        code: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          backgroundColor: Color(0xFF0D0D14),
          color: Color(0xFF00E5B0),
        ),
        blockquoteDecoration: BoxDecoration(
          color: const Color(0x337C4DFF),
          borderRadius: BorderRadius.circular(8),
        ),
        tableBorder: TableBorder.all(color: Colors.white24),
      ),
    );
  }
}

class _ExercisesTab extends StatelessWidget {
  final Lesson lesson;
  const _ExercisesTab({required this.lesson});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final exercise in lesson.exercises) ...[
          Card(
            child: ListTile(
              leading: const Icon(Icons.terminal, color: Color(0xFF00E5B0)),
              title: Text(exercise.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${exercise.points} points · ${exercise.language}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ExerciseScreen(exercise: exercise)),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _QuizTab extends StatelessWidget {
  final Lesson lesson;
  const _QuizTab({required this.lesson});

  @override
  Widget build(BuildContext context) {
    if (lesson.quiz.isEmpty) {
      return const Center(
        child: Text('Pas de quiz pour cette leçon.', style: TextStyle(color: Colors.white38)),
      );
    }
    return QuizScreen(lesson: lesson);
  }
}
