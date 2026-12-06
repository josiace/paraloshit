from rest_framework import serializers

from django.utils.text import slugify

from .models import Course, Exercise, Lesson, LessonProgress, QuizQuestion, Submission

SUBMISSION_RESULTS_LIMIT = 5


def unique_slug(model, text, instance=None, **filters):
    base = slugify(text)[:200] or "item"
    slug, i = base, 2
    qs = model.objects.filter(**filters)
    if instance and instance.pk:
        qs = qs.exclude(pk=instance.pk)
    while qs.filter(slug=slug).exists():
        slug = f"{base}-{i}"
        i += 1
    return slug


class CourseSerializer(serializers.ModelSerializer):
    slug = serializers.SlugField(required=False, allow_blank=True)
    lesson_count = serializers.SerializerMethodField()

    class Meta:
        model = Course
        fields = [
            "id", "title", "slug", "description", "language", "level",
            "order", "is_published", "lesson_count", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def create(self, validated_data):
        if not validated_data.get("slug"):
            validated_data["slug"] = unique_slug(Course, validated_data["title"])
        return super().create(validated_data)

    def update(self, instance, validated_data):
        if not validated_data.get("slug") and "title" in validated_data:
            validated_data["slug"] = unique_slug(Course, validated_data["title"], instance=instance)
        return super().update(instance, validated_data)

    def get_lesson_count(self, obj) -> int:
        return obj.lessons.filter(is_published=True).count()


class LessonSerializer(serializers.ModelSerializer):
    slug = serializers.SlugField(required=False, allow_blank=True)

    class Meta:
        model = Lesson
        fields = [
            "id", "course", "title", "slug", "order", "content",
            "is_published", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]

    def create(self, validated_data):
        if not validated_data.get("slug"):
            validated_data["slug"] = unique_slug(
                Lesson, validated_data["title"], course=validated_data["course"]
            )
        return super().create(validated_data)


class ExerciseSerializer(serializers.ModelSerializer):
    class Meta:
        model = Exercise
        fields = [
            "id", "lesson", "title", "statement", "language", "starter_code",
            "order", "points", "tests", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "created_at", "updated_at"]


class QuizQuestionSerializer(serializers.ModelSerializer):
    """Pour les étudiants : la bonne réponse n'est jamais exposée."""

    class Meta:
        model = QuizQuestion
        fields = ["id", "lesson", "question", "choices", "correct_index", "order"]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        if self.context.get("hide_answers"):
            data.pop("correct_index", None)
        return data


class QuizAnswerSerializer(serializers.Serializer):
    answers = serializers.DictField(
        child=serializers.IntegerField(), help_text="{question_id: index_choisi}"
    )


class SubmissionSerializer(serializers.ModelSerializer):
    exercise_title = serializers.CharField(source="exercise.title", read_only=True)

    class Meta:
        model = Submission
        fields = ["id", "exercise", "exercise_title", "code", "passed", "results", "created_at"]
        read_only_fields = ["id", "passed", "results", "created_at"]


class LessonProgressSerializer(serializers.ModelSerializer):
    class Meta:
        model = LessonProgress
        fields = ["id", "lesson", "completed_at"]


def full_bundle(courses) -> list:
    """Sérialise tout le contenu publié (utilisé pour la synchronisation hors ligne)."""
    return [
        {
            **CourseSerializer(course).data,
            "lessons": [
                {
                    **LessonSerializer(lesson).data,
                    "exercises": ExerciseSerializer(lesson.exercises.all(), many=True).data,
                    "quiz": QuizQuestionSerializer(
                        lesson.quiz_questions.all(), many=True, context={"hide_answers": True}
                    ).data,
                }
                for lesson in course.lessons.filter(is_published=True)
            ],
        }
        for course in courses
    ]
