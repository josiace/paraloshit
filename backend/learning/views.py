from django.db.models import Count, Q
from rest_framework import status, viewsets
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from .models import Course, Exercise, Lesson, LessonProgress, QuizQuestion, Submission
from .permissions import IsAdminOrReadOnly
from .runner import RunnerError, run_code
from .serializers import (
    CourseSerializer,
    ExerciseSerializer,
    LessonProgressSerializer,
    LessonSerializer,
    QuizAnswerSerializer,
    QuizQuestionSerializer,
    SubmissionSerializer,
    full_bundle,
)


class CourseViewSet(viewsets.ModelViewSet):
    serializer_class = CourseSerializer
    permission_classes = [IsAdminOrReadOnly]
    lookup_field = "slug"

    def get_queryset(self):
        qs = Course.objects.annotate(lesson_count=Count("lessons"))
        user = self.request.user
        if user.is_admin_role:
            return qs
        return qs.filter(is_published=True)

    def perform_create(self, serializer):
        serializer.save(created_by=self.request.user)

    @action(detail=False, methods=["get"], url_path="bundle")
    def bundle(self, request):
        """Tout le contenu publié en une requête : sert au cache hors ligne."""
        courses = (
            self.get_queryset().filter(is_published=True).prefetch_related(
                "lessons__exercises", "lessons__quiz_questions"
            )
        )
        return Response({"synced_at": request.user.id, "courses": full_bundle(courses)})


class LessonViewSet(viewsets.ModelViewSet):
    serializer_class = LessonSerializer
    permission_classes = [IsAdminOrReadOnly]

    def get_queryset(self):
        qs = Lesson.objects.select_related("course")
        if self.request.user.is_admin_role:
            return qs
        return qs.filter(is_published=True, course__is_published=True)

    def get_serializer_context(self):
        context = super().get_serializer_context()
        context["course_id"] = self.request.query_params.get("course")
        return context


class ExerciseViewSet(viewsets.ModelViewSet):
    serializer_class = ExerciseSerializer
    permission_classes = [IsAdminOrReadOnly]

    def get_permissions(self):
        if self.action == "submit":
            return [IsAuthenticated()]
        return super().get_permissions()

    def get_queryset(self):
        qs = Exercise.objects.select_related("lesson")
        if self.request.user.is_admin_role:
            return qs
        return qs.filter(lesson__is_published=True, lesson__course__is_published=True)

    @action(detail=True, methods=["post"], url_path="submit")
    def submit(self, request, pk=None):
        exercise = self.get_object()
        code = request.data.get("code", "")
        if not code.strip():
            return Response({"detail": "Le code ne peut pas être vide."},
                            status=status.HTTP_400_BAD_REQUEST)
        try:
            verdict = run_code(exercise.language, code, exercise.tests)
        except RunnerError as exc:
            return Response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        submission = Submission.objects.create(
            user=request.user, exercise=exercise, code=code,
            passed=verdict["passed"], results=verdict["results"],
        )
        data = SubmissionSerializer(submission).data
        data["xp_gained"] = exercise.points if verdict["passed"] else 0
        return Response(data)


class QuizQuestionViewSet(viewsets.ModelViewSet):
    serializer_class = QuizQuestionSerializer
    permission_classes = [IsAdminOrReadOnly]

    def get_queryset(self):
        qs = QuizQuestion.objects.select_related("lesson")
        if self.request.user.is_admin_role:
            return qs
        return qs.filter(lesson__is_published=True, lesson__course__is_published=True)

    def get_serializer_context(self):
        context = super().get_serializer_context()
        context["hide_answers"] = not self.request.user.is_admin_role
        return context


@api_view(["POST"])
def submit_quiz(request, lesson_id):
    """Corrige un quiz : {answers: {question_id: index}} -> score + corrections."""
    serializer = QuizAnswerSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    answers = serializer.validated_data["answers"]

    lesson = Lesson.objects.filter(
        Q(is_published=True) | Q(course__created_by=request.user), id=lesson_id
    ).first()
    if not lesson:
        return Response({"detail": "Leçon introuvable."}, status=status.HTTP_404_NOT_FOUND)

    questions = {q.id: q for q in lesson.quiz_questions.all()}
    results, score = [], 0
    for qid_str, chosen in answers.items():
        q = questions.get(int(qid_str))
        if not q:
            continue
        ok = chosen == q.correct_index
        score += int(ok)
        results.append({
            "question_id": q.id, "chosen": chosen, "correct_index": q.correct_index,
            "passed": ok, "explanation": q.explanation,
        })
    return Response({
        "score": score,
        "total": len(questions),
        "passed": score == len(questions) and len(questions) > 0,
        "results": results,
    })


@api_view(["GET", "POST"])
def progress(request):
    if request.method == "GET":
        items = LessonProgress.objects.filter(user=request.user).select_related("lesson")
        return Response(LessonProgressSerializer(items, many=True).data)

    lesson_id = request.data.get("lesson")
    if not lesson_id:
        return Response({"detail": "Champ 'lesson' requis."}, status=status.HTTP_400_BAD_REQUEST)
    lesson = Lesson.objects.filter(id=lesson_id).first()
    if not lesson:
        return Response({"detail": "Leçon introuvable."}, status=status.HTTP_404_NOT_FOUND)
    obj, created = LessonProgress.objects.get_or_create(user=request.user, lesson=lesson)
    return Response(LessonProgressSerializer(obj).data, status=201 if created else 200)


@api_view(["GET"])
def my_submissions(request):
    items = (
        Submission.objects.filter(user=request.user)
        .select_related("exercise")[:50]
    )
    return Response(SubmissionSerializer(items, many=True).data)
