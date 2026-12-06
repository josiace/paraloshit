from django.contrib.auth import get_user_model
from django.db import models

User = get_user_model()


class Course(models.Model):
    class Level(models.TextChoices):
        BEGINNER = "beginner", "Débutant"
        INTERMEDIATE = "intermediate", "Intermédiaire"
        ADVANCED = "advanced", "Avancé"

    title = models.CharField(max_length=200, verbose_name="titre")
    slug = models.SlugField(max_length=220, unique=True)
    description = models.TextField(blank=True)
    language = models.CharField(max_length=30, default="python")
    level = models.CharField(max_length=20, choices=Level.choices, default=Level.BEGINNER)
    order = models.PositiveIntegerField(default=0)
    is_published = models.BooleanField(default=False, verbose_name="publié")
    created_by = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL, related_name="courses")
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["order", "id"]
        verbose_name = "cours"

    def __str__(self):
        return self.title


class Lesson(models.Model):
    course = models.ForeignKey(Course, on_delete=models.CASCADE, related_name="lessons")
    title = models.CharField(max_length=200, verbose_name="titre")
    slug = models.SlugField(max_length=220)
    order = models.PositiveIntegerField(default=0)
    content = models.TextField(blank=True, verbose_name="contenu (markdown)")
    is_published = models.BooleanField(default=False, verbose_name="publié")
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["order", "id"]
        unique_together = [("course", "slug")]
        verbose_name = "leçon"

    def __str__(self):
        return f"{self.course} · {self.title}"


class Exercise(models.Model):
    lesson = models.ForeignKey(Lesson, on_delete=models.CASCADE, related_name="exercises")
    title = models.CharField(max_length=200, verbose_name="titre")
    statement = models.TextField(blank=True, verbose_name="énoncé (markdown)")
    language = models.CharField(max_length=30, default="python")
    starter_code = models.TextField(blank=True)
    order = models.PositiveIntegerField(default=0)
    points = models.PositiveIntegerField(default=10)
    tests = models.JSONField(default=list, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["order", "id"]
        verbose_name = "exercice"

    def __str__(self):
        return self.title


class QuizQuestion(models.Model):
    lesson = models.ForeignKey(Lesson, on_delete=models.CASCADE, related_name="quiz_questions")
    question = models.TextField()
    choices = models.JSONField(default=list)
    correct_index = models.PositiveIntegerField()
    explanation = models.TextField(blank=True)
    order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["order", "id"]
        verbose_name = "question de quiz"

    def __str__(self):
        return self.question[:60]


class Submission(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="submissions")
    exercise = models.ForeignKey(Exercise, on_delete=models.CASCADE, related_name="submissions")
    code = models.TextField()
    passed = models.BooleanField(default=False)
    results = models.JSONField(default=list)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "soumission"

    def __str__(self):
        return f"{self.user} · {self.exercise} · {'OK' if self.passed else 'KO'}"


class LessonProgress(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="progress")
    lesson = models.ForeignKey(Lesson, on_delete=models.CASCADE, related_name="progress")
    completed_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = [("user", "lesson")]
        verbose_name = "progression"

    def __str__(self):
        return f"{self.user} · {self.lesson}"
