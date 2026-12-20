"""Contract the macOS menu-bar app (macos/XiaoStatus) relies on: GET /api/health."""

from fastapi.testclient import TestClient

from xiao.dashboard.server import create_app


def test_health_contract_for_macos_status_app():
    client = TestClient(create_app(), base_url="http://127.0.0.1:8120")
    response = client.get("/api/health")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert isinstance(body["ts"], int)


def test_health_needs_no_token_even_when_one_is_configured():
    client = TestClient(create_app(auth_token="s3cret", loopback_only=False), base_url="http://127.0.0.1:8120")
    assert client.get("/api/health").status_code == 200


def test_no_endpoint_lists_received_commands():
    """The status app says 'no disponible' for received commands; keep that honest."""
    paths = {getattr(r, "path", "") for r in create_app().routes}
    assert not {p for p in paths if "command" in p or "inbox" in p or "received" in p}
