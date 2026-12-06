/// Modèles de données de l'application (mappage JSON <-> objets Dart).

class AppUser {
  final int id;
  final String username;
  final String email;
  final String role;
  final bool isAdmin;

  AppUser({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    required this.isAdmin,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as int,
        username: json['username'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: json['role'] as String? ?? 'student',
        isAdmin: json['is_admin'] as bool? ?? false,
      );
}

class Course {
  final int id;
  final String title;
  final String slug;
  final String description;
  final String language;
  final String level;
  final int order;
  final bool isPublished;
  final int lessonCount;
  final List<Lesson> lessons;

  Course({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.language,
    required this.level,
    required this.order,
    required this.isPublished,
    required this.lessonCount,
    this.lessons = const [],
  });

  factory Course.fromJson(Map<String, dynamic> json) => Course(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        description: json['description'] as String? ?? '',
        language: json['language'] as String? ?? 'python',
        level: json['level'] as String? ?? 'beginner',
        order: json['order'] as int? ?? 0,
        isPublished: json['is_published'] as bool? ?? false,
        lessonCount: json['lesson_count'] as int? ?? 0,
        lessons: (json['lessons'] as List<dynamic>? ?? [])
            .map((l) => Lesson.fromJson(l as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'slug': slug,
        'description': description,
        'language': language,
        'level': level,
        'order': order,
        'is_published': isPublished,
        'lesson_count': lessonCount,
        if (lessons.isNotEmpty) 'lessons': lessons.map((l) => l.toJson()).toList(),
      };

  static String levelLabel(String level) {
    switch (level) {
      case 'beginner':
        return 'Débutant';
      case 'intermediate':
        return 'Intermédiaire';
      case 'advanced':
        return 'Avancé';
      default:
        return level;
    }
  }
}

class Lesson {
  final int id;
  final int course;
  final String title;
  final String slug;
  final int order;
  final String content;
  final bool isPublished;
  final List<Exercise> exercises;
  final List<QuizQuestion> quiz;

  Lesson({
    required this.id,
    required this.course,
    required this.title,
    required this.slug,
    required this.order,
    required this.content,
    required this.isPublished,
    this.exercises = const [],
    this.quiz = const [],
  });

  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
        id: json['id'] as int,
        course: json['course'] as int,
        title: json['title'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        order: json['order'] as int? ?? 0,
        content: json['content'] as String? ?? '',
        isPublished: json['is_published'] as bool? ?? false,
        exercises: (json['exercises'] as List<dynamic>? ?? [])
            .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
            .toList(),
        quiz: (json['quiz'] as List<dynamic>? ?? [])
            .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'course': course,
        'title': title,
        'slug': slug,
        'order': order,
        'content': content,
        'is_published': isPublished,
        if (exercises.isNotEmpty)
          'exercises': exercises.map((e) => e.toJson()).toList(),
        if (quiz.isNotEmpty) 'quiz': quiz.map((q) => q.toJson()).toList(),
      };
}

class Exercise {
  final int id;
  final int lesson;
  final String title;
  final String statement;
  final String language;
  final String starterCode;
  final int order;
  final int points;
  final List<Map<String, dynamic>> tests;

  Exercise({
    required this.id,
    required this.lesson,
    required this.title,
    required this.statement,
    required this.language,
    required this.starterCode,
    required this.order,
    required this.points,
    this.tests = const [],
  });

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'] as int,
        lesson: json['lesson'] as int,
        title: json['title'] as String? ?? '',
        statement: json['statement'] as String? ?? '',
        language: json['language'] as String? ?? 'python',
        starterCode: json['starter_code'] as String? ?? '',
        order: json['order'] as int? ?? 0,
        points: json['points'] as int? ?? 10,
        tests: (json['tests'] as List<dynamic>? ?? [])
            .map((t) => Map<String, dynamic>.from(t as Map))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'lesson': lesson,
        'title': title,
        'statement': statement,
        'language': language,
        'starter_code': starterCode,
        'order': order,
        'points': points,
        'tests': tests,
      };
}

class QuizQuestion {
  final int id;
  final int lesson;
  final String question;
  final List<String> choices;
  final int order;

  QuizQuestion({
    required this.id,
    required this.lesson,
    required this.question,
    required this.choices,
    required this.order,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        id: json['id'] as int,
        lesson: json['lesson'] as int,
        question: json['question'] as String? ?? '',
        choices: (json['choices'] as List<dynamic>? ?? [])
            .map((c) => c.toString())
            .toList(),
        order: json['order'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'lesson': lesson,
        'question': question,
        'choices': choices,
        'order': order,
      };
}

class TestResult {
  final String name;
  final bool passed;
  final String message;

  TestResult({required this.name, required this.passed, required this.message});

  factory TestResult.fromJson(Map<String, dynamic> json) => TestResult(
        name: json['name'] as String? ?? 'Test',
        passed: json['passed'] as bool? ?? false,
        message: json['message'] as String? ?? '',
      );
}

class SubmissionResult {
  final bool passed;
  final List<TestResult> results;
  final int xpGained;

  SubmissionResult({
    required this.passed,
    required this.results,
    required this.xpGained,
  });

  factory SubmissionResult.fromJson(Map<String, dynamic> json) =>
      SubmissionResult(
        passed: json['passed'] as bool? ?? false,
        results: (json['results'] as List<dynamic>? ?? [])
            .map((r) => TestResult.fromJson(r as Map<String, dynamic>))
            .toList(),
        xpGained: json['xp_gained'] as int? ?? 0,
      );
}

class QuizCorrection {
  final int score;
  final int total;
  final bool passed;
  final List<QuizCorrectionItem> items;

  QuizCorrection({
    required this.score,
    required this.total,
    required this.passed,
    required this.items,
  });

  factory QuizCorrection.fromJson(Map<String, dynamic> json) => QuizCorrection(
        score: json['score'] as int? ?? 0,
        total: json['total'] as int? ?? 0,
        passed: json['passed'] as bool? ?? false,
        items: (json['results'] as List<dynamic>? ?? [])
            .map((r) => QuizCorrectionItem.fromJson(r as Map<String, dynamic>))
            .toList(),
      );
}

class QuizCorrectionItem {
  final int questionId;
  final int chosen;
  final int correctIndex;
  final bool passed;
  final String explanation;

  QuizCorrectionItem({
    required this.questionId,
    required this.chosen,
    required this.correctIndex,
    required this.passed,
    required this.explanation,
  });

  factory QuizCorrectionItem.fromJson(Map<String, dynamic> json) =>
      QuizCorrectionItem(
        questionId: json['question_id'] as int,
        chosen: json['chosen'] as int? ?? -1,
        correctIndex: json['correct_index'] as int? ?? -1,
        passed: json['passed'] as bool? ?? false,
        explanation: json['explanation'] as String? ?? '',
      );
}
