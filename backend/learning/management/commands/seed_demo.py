"""
Jeu de données de démonstration : 1 compte admin, 1 étudiant,
un cours « Python : les bases » avec 3 leçons, exercices et quiz.

Usage : python manage.py seed_demo
"""
from django.core.management.base import BaseCommand

from accounts.models import User
from learning.models import Course, Exercise, Lesson, QuizQuestion

COURSE_CONTENT = {
    "lessons": [
        {
            "title": "Variables et types",
            "slug": "variables-et-types",
            "content": """# Variables et types

En Python, une **variable** est un nom qui pointe vers une valeur. Pas besoin de déclarer le type !

```python
age = 25            # int
prix = 9.99         # float
nom = "Awa"         # str
actif = True        # bool
```

## Les types de base

| Type | Exemple | Description |
|------|---------|-------------|
| `int` | `42` | Nombres entiers |
| `float` | `3.14` | Nombres décimaux |
| `str` | `"bonjour"` | Texte |
| `bool` | `True` / `False` | Booléens |

## Conversion

```python
age = int("25")      # "25" -> 25
prix = float("9.99") # "9.99" -> 9.99
texte = str(42)      # 42 -> "42"
```

> 💡 Astuce : `type(x)` te dit toujours le type d'une variable.
""",
            "exercises": [
                {
                    "title": "Crée ta première variable",
                    "statement": """Crée une variable `nom` contenant ta chaîne de caractères préférée,
puis une variable `age` contenant un nombre entier.

Le programme doit afficher exactement :
```
Je m'appelle <nom> et j'ai <age> ans
```""",
                    "starter_code": "# Écris ton code ici\n",
                    "tests": [
                        {
                            "name": "Affichage correct",
                            "input": "",
                            "expected_output": "Je m'appelle Awa et j'ai 22 ans",
                        }
                    ],
                }
            ],
            "quiz": [
                {
                    "question": "Quel type pour la valeur 3.14 ?",
                    "choices": ["int", "float", "str", "bool"],
                    "correct_index": 1,
                    "explanation": "3.14 a une partie décimale, c'est donc un float.",
                },
                {
                    "question": "Que fait int(\"42\") ?",
                    "choices": ["Rien", "Convertit la chaîne en entier", "Crée une liste", "Affiche 42"],
                    "correct_index": 1,
                    "explanation": "int() convertit une chaîne de caractères en nombre entier.",
                },
            ],
        },
        {
            "title": "Conditions : if / elif / else",
            "slug": "conditions",
            "content": """# Conditions

Les conditions permettent d'exécuter du code **selon une situation**.

```python
note = 15

if note >= 16:
    print("Excellent !")
elif note >= 10:
    print("Admis.")
else:
    print("Il faut réviser.")
```

## Les opérateurs de comparaison

- `==` égal à · `!=` différent de
- `<` `<=` `>` `>=`

## Les opérateurs logiques

```python
if age >= 18 and a_le_permis:
    print("Tu peux conduire")
```

> ⚠️ En Python, l'indentation (4 espaces) délimite les blocs. Une erreur d'indentation = une erreur de syntaxe !
""",
            "exercises": [
                {
                    "title": "Majeur ou mineur ?",
                    "statement": """Lis un nombre entier depuis l'entrée standard (`input()`).
Affiche `majeur` si la valeur est supérieure ou égale à 18, sinon `mineur`.""",
                    "starter_code": "age = int(input())\n# Complète le code\n",
                    "tests": [
                        {"name": "Cas 20 ans", "input": "20\n", "expected_output": "majeur"},
                        {"name": "Cas 15 ans", "input": "15\n", "expected_output": "mineur"},
                        {"name": "Cas exact 18", "input": "18\n", "expected_output": "majeur"},
                    ],
                }
            ],
            "quiz": [
                {
                    "question": "Quel mot-clé teste une condition alternative ?",
                    "choices": ["elseif", "elif", "otherwise", "orif"],
                    "correct_index": 1,
                    "explanation": "En Python on écrit elif (contraction de else if).",
                }
            ],
        },
        {
            "title": "Boucles : for et while",
            "slug": "boucles",
            "content": """# Boucles

Répéter des actions sans copier-coller : voilà la promesse des boucles.

## La boucle `for`

```python
for i in range(5):
    print(i)   # 0, 1, 2, 3, 4
```

## La boucle `while`

```python
compteur = 3
while compteur > 0:
    print(compteur)
    compteur -= 1
```

## Parcourir une liste

```python
fruits = ["mangue", "ananas", "banane"]
for fruit in fruits:
    print(f"J'aime {fruit}")
```

> 💡 `break` sort immédiatement de la boucle, `continue` passe à l'itération suivante.
""",
            "exercises": [
                {
                    "title": "Table de multiplication",
                    "statement": """Affiche la table de 5 (de 5×1 à 5×10), une ligne par résultat :
```
5
10
15
...
50
```""",
                    "starter_code": "for i in range(1, 11):\n    # Affiche 5 × i\n    pass\n",
                    "tests": [
                        {
                            "name": "Table de 5 complète",
                            "input": "",
                            "expected_output": "5\n10\n15\n20\n25\n30\n35\n40\n45\n50",
                        }
                    ],
                }
            ],
            "quiz": [
                {
                    "question": "Combien de fois s'exécute `for i in range(3)` ?",
                    "choices": ["2 fois", "3 fois", "4 fois", "Une infinité"],
                    "correct_index": 1,
                    "explanation": "range(3) produit 0, 1, 2 soit 3 itérations.",
                }
            ],
        },
    ]
}


class Command(BaseCommand):
    help = "Crée un cours de démonstration avec leçons, exercices et quiz."

    def handle(self, *args, **options):
        admin, created = User.objects.get_or_create(
            username="admin",
            defaults={"email": "admin@codenaka.local", "role": User.Roles.ADMIN, "is_superuser": True},
        )
        if created:
            admin.set_password("admin1234")
            admin.save()

        student, created = User.objects.get_or_create(
            username="etudiant",
            defaults={"email": "etudiant@codenaka.local", "role": User.Roles.STUDENT},
        )
        if created:
            student.set_password("etudiant1234")
            student.save()

        course, created = Course.objects.get_or_create(
            slug="python-les-bases",
            defaults={
                "title": "Python : les bases",
                "description": "Apprends les fondamentaux de Python : variables, conditions, boucles. "
                               "Chaque leçon contient des explications, un quiz et des exercices corrigés automatiquement.",
                "language": "python",
                "level": Course.Level.BEGINNER,
                "is_published": True,
                "created_by": admin,
            },
        )
        if not created:
            self.stdout.write(self.style.WARNING("Cours de démo déjà présent, rien à faire."))
            return

        for order, lesson_data in enumerate(COURSE_CONTENT["lessons"]):
            lesson = Lesson.objects.create(course=course, order=order, is_published=True, **{
                k: v for k, v in lesson_data.items() if k in ("title", "slug", "content")
            })
            for ex_order, ex in enumerate(lesson_data["exercises"]):
                Exercise.objects.create(
                    lesson=lesson, order=ex_order, language="python", **ex
                )
            for q_order, q in enumerate(lesson_data["quiz"]):
                QuizQuestion.objects.create(lesson=lesson, order=q_order, **q)

        self.stdout.write(self.style.SUCCESS(
            "Démo créée : admin/admin1234 (administrateur), etudiant/etudiant1234 (étudiant)."
        ))
