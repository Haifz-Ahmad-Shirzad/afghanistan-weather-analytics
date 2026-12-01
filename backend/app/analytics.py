import csv
from datetime import date
from decimal import Decimal

MEASURES = {
    "temperature": ("TemperatureSum", "TemperatureValidCount"),
    "humidity": ("HumiditySum", "HumidityValidCount"),
    "rainfall": ("TotalRainfall", "RainfallValidCount"),
    "wind": ("WindSpeedSum", "WindValidCount"),
    "pressure": ("PressureSum", "PressureValidCount"),
}
EVENTS = {"heat":"ExtremeHeatCount","cold":"ExtremeColdCount","rain":"HeavyRainfallCount","wind":"StrongWindCount"}
SEASONS = ("Winter","Spring","Summer","Autumn")
COLUMNS = ["StationKey","StationName","Province","District","FullDate","ObservationCount","TotalExtremeEvents", *[c for pair in MEASURES.values() for c in pair], *EVENTS.values()]

def season(month):
    return SEASONS[(month % 12)//3]

def read_rows(path):
    rows, seen = [], set()
    with open(path, encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        if not set(COLUMNS).issubset(reader.fieldnames or []):
            raise ValueError("Missing required export columns")
        for x in reader:
            day = date.fromisoformat(x["FullDate"])
            key = (int(x["StationKey"]), day)
            if key[0] <= 0 or key in seen or not 2021 <= day.year <= 2025:
                raise ValueError("Duplicate or out-of-period station-day")
            seen.add(key)
            n = int(x["ObservationCount"])
            if not 0 <= n <= 24:
                raise ValueError("Invalid observation count")
            row = {"date":day.isoformat(),"province":x["Province"],"district":x["District"],"station":key[0],"observations":n,"events":int(x["TotalExtremeEvents"]),"event_types":{k:int(x[c]) for k,c in EVENTS.items()}}
            if not all(x[c].strip() for c in ("Province","District","StationName")):
                raise ValueError("Missing geography or station")
            if any(v<0 or v>n for v in row["event_types"].values()) or sum(row["event_types"].values()) != row["events"]:
                raise ValueError("Invalid event counts")
            for k,(s,c) in MEASURES.items():
                count = int(x[c])
                if not 0 <= count <= n or (count and not x[s].strip()):
                    raise ValueError("Invalid valid count or missing sum")
                total = Decimal(x[s] or "0")
                if not total.is_finite() or abs(total) > Decimal("1000000") or (not count and total != 0) or (k!="temperature" and total<0):
                    raise ValueError("Invalid measurement sum")
                row[k] = (total,count)
            rows.append(row)
    if not rows:
        raise ValueError("Empty export")
    return rows

def aggregate(rows):
    n = sum(r["observations"] for r in rows)
    events = sum(r["events"] for r in rows)
    out = {"observations":n,"events":events,"stations":len({r["station"] for r in rows}),"event_rate":round(events*1000/n,2) if n else None}
    for k in MEASURES:
        total = sum(r[k][0] for r in rows)
        count = sum(r[k][1] for r in rows)
        out[k] = float(round(total if k=="rainfall" else total/count,2)) if count else None
    return out

def breakdown(rows, key):
    groups = {}
    for r in rows:
        groups.setdefault(key(r), []).append(r)
    return groups
