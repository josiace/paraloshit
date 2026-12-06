import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/models.dart';
import '../../providers/app_state.dart';
import 'course_form_screen.dart';
import 'lesson_form_screen.dart';

/// Espace administrateur : gestion des cours, leçons, exercices et quiz.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  bool _loading = true;
  List<Course> _courses = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final state = context.read<AppState>();
    try {
      if (state.isOnline) {
        _courses = await state.api.courses();
      } else {
        _courses = state.courses;
      }
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Chargement impossible (hors ligne ?).';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CourseFormScreen()),
          );
          _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('Nouveau cours'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, textAlign: TextAlign.center))
              : _courses.isEmpty
                  ? const Center(child: Text('Aucun cours. Crée le premier !'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _courses.length,
                      itemBuilder: (context, index) {
                        final course = _courses[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: Icon(
                              course.isPublished ? Icons.public : Icons.lock_outline,
                              color: course.isPublished ? const Color(0xFF00E5B0) : Colors.white38,
                            ),
                            title: Text(course.title,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${course.lessons.isNotEmpty ? course.lessons.length : course.lessonCount} leçons · '
                              '${course.language} · ${Course.levelLabel(course.level)}'
                              '${course.isPublished ? '' : ' · brouillon'}',
                            ),
                            trailing: const Icon(Icons.edit_outlined, size: 20),
                            onTap: () => _openCourse(course),
                          ),
                        );
                      },
                    ),
    );
  }

  Future<void> _openCourse(Course course) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _CourseAdminDetail(course: course),
      ),
    );
    _load();
  }
}

class _CourseAdminDetail extends StatelessWidget {
  final Course course;
  const _CourseAdminDetail({required this.course});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(course.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => LessonFormScreen(courseId: course.id)),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle leçon'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Modifier le cours'),
              subtitle: const Text('Titre, description, niveau, publication'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CourseFormScreen(course: course)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (course.lessons.isEmpty && course.lessonCount == 0)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Aucune leçon. Ajoute la première !',
                  style: TextStyle(color: Colors.white38))),
            ),
          for (final lesson in course.lessons)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  lesson.isPublished ? Icons.menu_book_outlined : Icons.edit_note,
                  color: lesson.isPublished ? const Color(0xFF00E5B0) : Colors.white38,
                ),
                title: Text(lesson.title),
                subtitle: Text(
                  '${lesson.exercises.length} exercice(s) · ${lesson.quiz.length} question(s) de quiz',
                ),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LessonFormScreen(courseId: course.id, lesson: lesson),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
