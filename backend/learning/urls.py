from django.urls import include, path
from rest_framework.routers import DefaultRouter

from . import views

router = DefaultRouter()
router.register("courses", views.CourseViewSet, basename="course")
router.register("lessons", views.LessonViewSet, basename="lesson")
router.register("exercises", views.ExerciseViewSet, basename="exercise")
router.register("quiz-questions", views.QuizQuestionViewSet, basename="quiz-question")

urlpatterns = [
    path("", include(router.urls)),
    path("lessons/<int:lesson_id>/quiz/submit/", views.submit_quiz, name="quiz-submit"),
    path("progress/", views.progress, name="progress"),
    path("submissions/", views.my_submissions, name="submissions"),
]
