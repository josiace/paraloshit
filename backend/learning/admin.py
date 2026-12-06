from django.contrib import admin

from .models import Course, Exercise, Lesson, LessonProgress, QuizQuestion, Submission


@admin.register(Course)
class CourseAdmin(admin.ModelAdmin):
    list_display = ["title", "language", "level", "is_published", "order"]
    list_filter = ["language", "level", "is_published"]
    prepopulated_fields = {"slug": ("title",)}


@admin.register(Lesson)
class LessonAdmin(admin.ModelAdmin):
    list_display = ["title", "course", "order", "is_published"]
    list_filter = ["course", "is_published"]
    prepopulated_fields = {"slug": ("title",)}


@admin.register(Exercise)
class ExerciseAdmin(admin.ModelAdmin):
    list_display = ["title", "lesson", "language", "points", "order"]
    list_filter = ["language"]


@admin.register(QuizQuestion)
class QuizQuestionAdmin(admin.ModelAdmin):
    list_display = ["question", "lesson", "order"]
    list_filter = ["lesson"]


@admin.register(Submission)
class SubmissionAdmin(admin.ModelAdmin):
    list_display = ["user", "exercise", "passed", "created_at"]
    list_filter = ["passed"]


@admin.register(LessonProgress)
class LessonProgressAdmin(admin.ModelAdmin):
    list_display = ["user", "lesson", "completed_at"]
