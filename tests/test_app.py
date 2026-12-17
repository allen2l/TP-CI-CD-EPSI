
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
        assert response.get_json() == {"version": "9.9.9"}
