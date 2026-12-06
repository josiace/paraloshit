import 'package:flutter_test/flutter_test.dart';
import 'package:codenaka/models/models.dart';

void main() {
  test('Course.fromJson parse un cours avec leçons, exercices et quiz', () {
    final course = Course.fromJson({
      'id': 1,
      'title': 'Python : les bases',
      'slug': 'python-les-bases',
      'description': 'desc',
      'language': 'python',
      'level': 'beginner',
      'order': 0,
      'is_published': true,
      'lesson_count': 1,
      'lessons': [
        {
          'id': 10,
          'course': 1,
          'title': 'Variables',
          'slug': 'variables',
          'order': 0,
          'content': '# Cours',
          'is_published': true,
          'exercises': [
            {
              'id': 100,
              'lesson': 10,
              'title': 'Exo 1',
              'statement': 'Fais ci',
              'language': 'python',
              'starter_code': '',
              'order': 0,
              'points': 10,
              'tests': [
                {'name': 'T1', 'input': '', 'expected_output': 'Bonjour'}
              ],
            }
          ],
          'quiz': [
            {
              'id': 200,
              'lesson': 10,
              'question': 'Quel type ?',
              'choices': ['int', 'float'],
              'order': 0,
            }
          ],
        }
      ],
    });

    expect(course.title, 'Python : les bases');
    expect(course.lessons.length, 1);
    expect(course.lessons.first.exercises.first.tests.length, 1);
    expect(course.lessons.first.quiz.first.choices.length, 2);
  });

  test('Course.toJson -> fromJson reste stable (cache hors ligne)', () {
    final course = Course.fromJson({
      'id': 2,
      'title': 'Test',
      'slug': 'test',
      'description': '',
      'language': 'python',
      'level': 'advanced',
      'order': 3,
      'is_published': true,
      'lesson_count': 0,
    });
    final restored = Course.fromJson(course.toJson());
    expect(restored.title, 'Test');
    expect(restored.level, 'advanced');
    expect(restored.order, 3);
  });

  test('SubmissionResult et QuizCorrection se décodent', () {
    final submission = SubmissionResult.fromJson({
      'passed': false,
      'xp_gained': 0,
      'results': [
        {'name': 'T1', 'passed': false, 'message': 'Attendu A, obtenu B'}
      ],
    });
    expect(submission.passed, isFalse);
    expect(submission.results.first.message, contains('Attendu'));

    final quiz = QuizCorrection.fromJson({
      'score': 1,
      'total': 2,
      'passed': false,
      'results': [
        {
          'question_id': 5,
          'chosen': 0,
          'correct_index': 1,
          'passed': false,
          'explanation': 'Non',
        }
      ],
    });
    expect(quiz.score, 1);
    expect(quiz.items.first.correctIndex, 1);
  });
}
