from fastapi.testclient import TestClient
from app.main import app, dataset, aggregate

def test_demo(monkeypatch):
    monkeypatch.delenv("ANALYTICS_CSV", raising=False)
    dataset.cache_clear()
    client = TestClient(app)
    assert client.get("/health").json()["status"] == "ok"
    result = client.get("/api/v1/dashboard?year=2024&province=Kabul").json()
    assert result["mode"] == "demo"
    assert result["summary"]["observations"] == 288
    assert len(result["monthly"]) == 12
    assert client.get("/api/v1/dashboard?year=2000").status_code == 422
    dataset.cache_clear()

def test_weighted():
    rows = [{"station":"a","observations":1,"events":0,**{k:(10,1) for k in ["temperature","humidity","rainfall","wind","pressure"]}},{"station":"b","observations":3,"events":1,**{k:(60,3) for k in ["temperature","humidity","rainfall","wind","pressure"]}}]
    assert aggregate(rows)["temperature"] == 17.5
    assert aggregate(rows)["rainfall"] == 70
