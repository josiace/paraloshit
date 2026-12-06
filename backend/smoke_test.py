import json

import django
import os

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings")
django.setup()

from django.test import Client

c = Client()

r = c.post("/api/auth/login/", data=json.dumps({"username": "etudiant", "password": "etudiant1234"}), content_type="application/json")
assert r.status_code == 200, r.content
tok = r.json()["access"]
H = {"HTTP_AUTHORIZATION": f"Bearer {tok}"}
print("login OK")

r = c.get("/api/courses/", **H)
assert r.status_code == 200 and len(r.json()) >= 1, r.content
print("courses OK :", [course["title"] for course in r.json()])

exercises = c.get("/api/exercises/", **H).json()
exid = exercises[0]["id"]

r = c.post(f"/api/exercises/{exid}/submit/", data=json.dumps({"code": 'print("coucou")'}), content_type="application/json", **H)
body = r.json()
assert r.status_code == 200 and body["passed"] is False, body
print("submit KO detecté :", body["results"][0]["message"][:70])

good = 'nom = "Awa"\nage = 22\nprint(f"Je m\'appelle {nom} et j\'ai {age} ans")'
r = c.post(f"/api/exercises/{exid}/submit/", data=json.dumps({"code": good}), content_type="application/json", **H)
body = r.json()
assert r.status_code == 200 and body["passed"] is True, body
print("submit OK validé, xp :", body["xp_gained"])

r = c.post("/api/courses/", data=json.dumps({"title": "Hack"}), content_type="application/json", **H)
assert r.status_code == 403, r.status_code
print("étudiant bloqué en écriture (403) OK")

admin = Client()
tok_a = admin.post("/api/auth/login/", data=json.dumps({"username": "admin", "password": "admin1234"}), content_type="application/json").json()["access"]
r = admin.post("/api/courses/", data=json.dumps({"title": "Cours admin", "is_published": False}), content_type="application/json", HTTP_AUTHORIZATION=f"Bearer {tok_a}")
assert r.status_code == 201, r.content
print("admin peut créer un cours (201) OK")

bundle = c.get("/api/courses/bundle/", **H).json()
l0 = bundle["courses"][0]["lessons"][0]
assert "correct_index" not in l0["quiz"][0], "les réponses ne doivent pas fuiter !"
print("bundle hors ligne OK, réponses de quiz masquées OK")

lesson_id = l0["id"]
answers = {str(q["id"]): 1 for q in l0["quiz"]}
r = c.post(f"/api/lessons/{lesson_id}/quiz/submit/", data=json.dumps({"answers": answers}), content_type="application/json", **H)
body = r.json()
assert body["score"] == body["total"] and body["passed"] is True, body
print("quiz correction OK :", body["score"], "/", body["total"])

r = c.post("/api/progress/", data=json.dumps({"lesson": lesson_id}), content_type="application/json", **H)
assert r.status_code in (200, 201), r.content
r = c.get("/api/progress/", **H)
assert len(r.json()) == 1
print("progression OK")

r = c.get("/api/auth/me/", **H)
assert r.json()["is_admin"] is False
r = admin.get("/api/auth/me/", HTTP_AUTHORIZATION=f"Bearer {tok_a}")
assert r.json()["is_admin"] is True
print("rôles OK (student/admin)")

print("\nTOUS LES TESTS API PASSENT ✓")
