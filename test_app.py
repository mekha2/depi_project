import os
import pytest
from app.app import app


@pytest.fixture
def client():
    app.config["TESTING"] = True
    app_dir = os.path.join(os.path.dirname(os.path.dirname(__file__)), "app")
    original_cwd = os.getcwd()
    os.chdir(app_dir)
    try:
        with app.test_client() as client:
            yield client
    finally:
        os.chdir(original_cwd)


def test_home_endpoint(client):
    response = client.get("/")
    assert response.status_code == 200