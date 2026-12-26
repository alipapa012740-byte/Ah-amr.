"""Small integration smoke tests for the AH AI API (run with pytest)."""
import os
import tempfile

os.environ["AH_DATABASE_PATH"] = os.path.join(tempfile.gettempdir(), "ah_ai_v052_pytest.db")

from fastapi.testclient import TestClient
from app.main import app


def test_health_and_account_chat_lifecycle():
    with TestClient(app) as client:
        assert client.get("/health").json()["version"] == "0.5.2"
        email = "smoke-v052@example.com"
        client.post("/auth/register", json={"email": email, "password": "SafePassphrase123"})
        login = client.post("/auth/login", json={"email": email, "password": "SafePassphrase123"})
        assert login.status_code == 200
        headers = {"Authorization": f"Bearer {login.json()['access_token']}"}

        first = client.post("/chat", headers=headers, json={"message": "مرحبا"})
        assert first.status_code == 200
        conversation_id = first.json()["conversation_id"]
        second = client.post("/chat", headers=headers, json={"message": "كمل", "conversation_id": conversation_id})
        assert second.status_code == 200
        assert second.json()["conversation_id"] == conversation_id
        assert len(client.get(f"/conversations/{conversation_id}/messages", headers=headers).json()) == 4

        assert client.patch(f"/conversations/{conversation_id}", headers=headers, json={"title": "اختبار"}).status_code == 200
        assert client.delete(f"/conversations/{conversation_id}", headers=headers).status_code == 200
        assert client.get(f"/conversations/{conversation_id}/messages", headers=headers).status_code == 404
