import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../lesson/lesson_screen.dart';

class CourseDetailScreen extends StatelessWidget {
  final Course course;
  const CourseDetailScreen({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final live = state.courseBySlug(course.slug) ?? course;

    return Scaffold(
      appBar: AppBar(title: Text(live.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (live.description.isNotEmpty)
            Text(live.description, style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 20),
          for (var i = 0; i < live.lessons.length; i++) ...[
            _LessonTile(index: i + 1, lesson: live.lessons[i]),
            const SizedBox(height: 10),
          ],
          if (live.lessons.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Ce cours n\'a pas encore de leçon publiée.',
                  style: TextStyle(color: Colors.white38))),
            ),
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final int index;
  final Lesson lesson;
  const _LessonTile({required this.index, required this.lesson});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final done = state.completedLessons.contains(lesson.id);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: done ? const Color(0xFF00E5B0) : const Color(0x337C4DFF),
          child: done
              ? const Icon(Icons.check, color: Colors.black)
              : Text('$index', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        title: Text(lesson.title),
        subtitle: Text(
          [
            if (lesson.quiz.isNotEmpty) '${lesson.quiz.length} question(s) de quiz',
            if (lesson.exercises.isNotEmpty)
              '${lesson.exercises.length} exercice(s) à coder',
          ].join(' · '),
          style: const TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
        ),
      ),
    );
  }
}
