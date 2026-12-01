import os
from functools import lru_cache
from decimal import InvalidOperation
from typing import Literal
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from .analytics import MEASURES, EVENTS, SEASONS, aggregate, read_rows, season, breakdown

app = FastAPI(title="Afghanistan Weather Analytics", version="0.2.0")
app.add_middleware(CORSMiddleware, allow_origins=[s.strip() for s in os.getenv("CORS_ORIGINS","http://localhost:5173").split(",") if s.strip()], allow_methods=["GET"], allow_headers=["*"])

@lru_cache(maxsize=1)
def dataset():
    path = os.getenv("ANALYTICS_CSV")
    if path:
        return "warehouse_export", read_rows(path)
    return "demo", [
        {"date":f"{y}-{m:02d}-01","province":p,"district":"Demo district","station":i,"observations":24,
         **{k:(v,24) for k,v in {"temperature":(m-6)*48+i*24,"humidity":1320+i*24,"rainfall":8+m,"wind":480+i*24,"pressure":23160}.items()},
         "events":m%4,"event_types":{k:(m%4 if k==("cold" if m<3 or m==12 else "wind") else 0) for k in EVENTS}}
        for y in range(2021,2026) for m in range(1,13) for i,p in enumerate(["Kabul","Kandahar","Herat","Bamyan"])
    ]

def source():
    try:
        return dataset()
    except (OSError, ValueError, KeyError, TypeError, InvalidOperation) as exc:
        raise HTTPException(503,"Analytical dataset unavailable or invalid") from exc

@app.get("/health")
def health():
    return {"status":"ok"}

@app.get("/api/v1/metadata")
def metadata():
    mode, rows = source()
    return {"mode":mode,"synthetic":True,"provinces":sorted({r["province"] for r in rows}),"years":sorted({int(r["date"][:4]) for r in rows}),"seasons":SEASONS}

@app.get("/api/v1/dashboard")
def dashboard(year: int | None = Query(None,ge=2021,le=2025), province: str | None = Query(None,max_length=100), month: int | None = Query(None,ge=1,le=12), season_name: Literal["Winter","Spring","Summer","Autumn"] | None = None):
    mode, rows = source()
    selected = [r for r in rows if (year is None or r["date"][:4]==str(year)) and (province is None or r["province"]==province) and (month is None or int(r["date"][5:7])==month) and (season_name is None or season(int(r["date"][5:7]))==season_name)]
    def grouped(field, key):
        return [{field:k,**aggregate(v)} for k,v in sorted(breakdown(selected,key).items())]
    return {"mode":mode,"synthetic":True,"summary":aggregate(selected),
            "monthly":grouped("month",lambda r:r["date"][:7]),
            "provinces":grouped("province",lambda r:r["province"]),
            "seasonal":grouped("season",lambda r:season(int(r["date"][5:7]))),
            "event_types":[{"type":k,"count":sum(r["event_types"][k] for r in selected)} for k in EVENTS],
            "quality":[{"measure":k,"valid":sum(r[k][1] for r in selected),"missing":sum(r["observations"]-r[k][1] for r in selected)} for k in MEASURES]}
