import csv
import os
from datetime import date
from pathlib import Path
from functools import lru_cache
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="Afghanistan Weather Analytics", version="0.1.0")
app.add_middleware(CORSMiddleware, allow_origins=os.getenv("CORS_ORIGINS", "http://localhost:5173").split(","), allow_methods=["GET"], allow_headers=["*"])
MEASURES = {"temperature": "Temperature", "humidity": "Humidity", "rainfall": "Rainfall", "wind": "WindSpeed", "pressure": "Pressure"}

@lru_cache(maxsize=1)
def dataset():
    path = os.getenv("ANALYTICS_CSV")
    if not path:
        return "demo", [
            {"date": f"{y}-{m:02d}-01", "province": p, "station": p+" demo", "observations": 24,
             **{k: (v, 24) for k,v in {"temperature": (m-6)*48+i*24, "humidity": 1320+i*24, "rainfall": 8+m, "wind": 480+i*24, "pressure": 23160}.items()},
             "events": m % 4}
            for y in range(2021,2026) for m in range(1,13) for i,p in enumerate(["Kabul","Kandahar","Herat","Bamyan"])]
    rows = []
    with Path(path).open(encoding="utf-8-sig", newline="") as f:
        for x in csv.DictReader(f):
            row = {"date": date.fromisoformat(x["FullDate"][:10]).isoformat(), "province": x["Province"], "station": x["StationName"], "observations": int(x["ObservationCount"]), "events": int(x["TotalExtremeEvents"])}
            for k,prefix in MEASURES.items():
                sum_col = "TotalRainfall" if k=="rainfall" else prefix+"Sum"
                count_col = "WindValidCount" if k=="wind" else prefix+"ValidCount"
                row[k] = (float(x[sum_col] or 0), int(x[count_col]))
            rows.append(row)
    return "warehouse_export", rows

def source():
    try:
        return dataset()
    except (OSError, ValueError, KeyError) as exc:
        raise HTTPException(503, "Analytical dataset unavailable or invalid") from exc

def aggregate(rows):
    out = {"observations": sum(r["observations"] for r in rows), "events": sum(r["events"] for r in rows), "stations": len({r["station"] for r in rows})}
    for k in MEASURES:
        total = sum(r[k][0] for r in rows)
        count = sum(r[k][1] for r in rows)
        out[k] = round(total if k=="rainfall" else total/count, 2) if count else None
    return out

@app.get("/health")
def health():
    return {"status":"ok"}

@app.get("/api/v1/metadata")
def metadata():
    mode, rows = source()
    return {"mode":mode, "synthetic":True, "provinces":sorted({r["province"] for r in rows}), "years":sorted({int(r["date"][:4]) for r in rows})}

@app.get("/api/v1/dashboard")
def dashboard(year: int | None = Query(None, ge=2021, le=2025), province: str | None = Query(None,max_length=100)):
    mode, rows = source()
    selected = [r for r in rows if (year is None or r["date"][:4]==str(year)) and (province is None or r["province"]==province)]
    months = {}
    provinces = {}
    for r in selected:
        months.setdefault(r["date"][:7], []).append(r)
        provinces.setdefault(r["province"], []).append(r)
    return {"mode":mode,"synthetic":True,"summary":aggregate(selected),"monthly":[{"month":k,**aggregate(v)} for k,v in sorted(months.items())],"provinces":[{"province":k,**aggregate(v)} for k,v in sorted(provinces.items())]}
