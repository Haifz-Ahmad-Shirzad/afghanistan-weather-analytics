import csv
import pytest
from app.analytics import COLUMNS, MEASURES, EVENTS, read_rows, aggregate, season
from app.main import dashboard, dataset

def test_season():
    assert [season(m) for m in (12,3,6,9)] == ["Winter","Spring","Summer","Autumn"]

def test_filters(monkeypatch):
    monkeypatch.delenv("ANALYTICS_CSV",raising=False)
    dataset.cache_clear()
    from fastapi.testclient import TestClient
    from app.main import app
    client=TestClient(app)
    data=client.get("/api/v1/dashboard?year=2024&season_name=Winter&province=Kabul").json()
    assert data["summary"]["observations"]==72
    assert sum(x["count"] for x in data["event_types"])==data["summary"]["events"]
    assert client.get("/api/v1/dashboard?month=13").status_code==422
    dataset.cache_clear()

def test_export_validation(tmp_path):
    p=tmp_path/"data.csv"
    row={"StationKey":1,"StationName":"Synthetic","Province":"Kabul","District":"Kabul","FullDate":"2024-01-01","ObservationCount":2,"TotalExtremeEvents":0}
    for s,c in MEASURES.values():
        row[s]=10
        row[c]=2
    for c in EVENTS.values():
        row[c]=0
    with p.open("w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=COLUMNS)
        w.writeheader()
        w.writerow(row)
    assert aggregate(read_rows(p))["temperature"]==5
    with p.open("a",newline="") as f:
        csv.DictWriter(f,fieldnames=COLUMNS).writerow(row)
    with pytest.raises(ValueError):
        read_rows(p)
