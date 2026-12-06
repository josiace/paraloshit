"""
Exécution sécurisée du code soumis par les étudiants.

Le code tourne dans un sous-processus isolé avec :
- un timeout strict,
- une sortie limitée en taille,
- un répertoire temporaire jetable,
- des variables d'environnement minimales.

Formats de tests acceptés (JSON, champ `tests` de l'exercice) :
  {"name": "…", "input": "…", "expected_output": "…"}   -> stdin/stdout
  {"name": "…", "assert_code": "assert f(2) == 4"}      -> code Python exécuté
                                                          après le code de l'étudiant
"""
import json
import os
import subprocess
import tempfile

from django.conf import settings

RUNNERS = {
    "python": ["python3"],
    "javascript": ["node"],
}


class RunnerError(Exception):
    pass


def _normalize(text: str) -> str:
    return "\n".join(line.rstrip() for line in text.strip().splitlines())


def run_code(language: str, code: str, tests: list) -> dict:
    if language not in RUNNERS:
        raise RunnerError(f"Langage non supporté : {language}")
    if not RUNNERS[language][0] in _available_interpreters():
        raise RunnerError(f"Interpréteur {language} indisponible sur le serveur.")

    timeout, max_output, max_code = _limits()
    if len(code) > max_code:
        raise RunnerError("Code trop long.")

    results = []
    all_passed = True
    for test in tests or []:
        name = test.get("name", f"Test {len(results) + 1}")
        try:
            passed, details = _run_single(language, code, test, timeout, max_output)
        except subprocess.TimeoutExpired:
            passed, details = False, "Temps dépassé (boucle infinie ?)"
        except RunnerError as exc:
            passed, details = False, str(exc)
        results.append({"name": name, "passed": passed, "message": details})
        all_passed = all_passed and passed

    return {"passed": all_passed, "results": results}


def _run_single(language, code, test, timeout, max_output):
    with tempfile.TemporaryDirectory() as tmp:
        ext = ".py" if language == "python" else ".js"
        path = os.path.join(tmp, f"solution{ext}")
        source = code
        if language == "python" and test.get("assert_code"):
            source = f"{code}\n\n{test['assert_code']}\nprint('OK')\n"
            expected = "OK"
        else:
            expected = test.get("expected_output", "")

        with open(path, "w", encoding="utf-8") as fh:
            fh.write(source)

        proc = subprocess.run(
            RUNNERS[language] + [path],
            input=test.get("input", ""),
            capture_output=True,
            text=True,
            timeout=timeout,
            cwd=tmp,
            env={"PATH": "/usr/local/bin:/usr/bin:/bin", "HOME": tmp, "PYTHONDONTWRITEBYTECODE": "1"},
        )

        stderr = proc.stderr[-max_output:] if proc.stderr else ""
        if language == "python" and test.get("assert_code"):
            passed = proc.returncode == 0 and _normalize(proc.stdout) == expected
            message = "" if passed else (stderr or f"Attendu « {expected} », obtenu « {proc.stdout.strip()[:200]} »")
        else:
            passed = proc.returncode == 0 and _normalize(proc.stdout) == _normalize(expected)
            message = "" if passed else (stderr or f"Attendu « {_normalize(expected)[:200]} », obtenu « {_normalize(proc.stdout)[:200]} »")
        return passed, message


def _limits():
    cfg = settings.CODE_RUNNER
    return cfg["TIMEOUT_SECONDS"], cfg["MAX_OUTPUT_BYTES"], cfg["MAX_CODE_LENGTH"]


def _available_interpreters():
    found = set()
    for lang, cmd in RUNNERS.items():
        try:
            subprocess.run(
                cmd + ["--version"], capture_output=True, text=True, timeout=5,
                env={"PATH": "/usr/local/bin:/usr/bin:/bin"},
            )
            found.add(cmd[0])
        except (OSError, subprocess.SubprocessError):
            continue
    return found
