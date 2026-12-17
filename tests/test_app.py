
from app import app


def test_home():
    with app.test_client() as client:
        response = client.get("/")
        assert response.status_code == 200


def test_health():
    with app.test_client() as client:
        response = client.get("/health")
        assert response.status_code == 200
        assert response.get_json() == {"status": "ok"}


def test_version():
    with app.test_client() as client:
        response = client.get("/version")
        assert response.status_code == 200
        assert response.get_json() == {"version": "1.0.0"}


def test_not_found():
    with app.test_client() as client:
        response = client.get("/route-inexistante")
        assert response.status_code == 404


def test_add_task(monkeypatch):
    tasks = []

    monkeypatch.setattr("app.load_tasks", lambda: tasks)
    monkeypatch.setattr("app.save_tasks", lambda tasks: None)

    with app.test_client() as client:
        response = client.post(
            "/add",
            data={"newTask": "Tache de test"}
        )

        assert response.status_code == 302
        assert response.headers["Location"] == "/"
        assert tasks == ["Tache de test"]
