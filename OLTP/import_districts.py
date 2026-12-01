import os

import json
import csv
from pathlib import Path
import pyodbc

# ==========================================
# CONFIGURATION
# ==========================================

BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"

DISTRICTS_JSON = DATA_DIR / "all-district.json"
PROVINCES_CSV = DATA_DIR / "all-flat.csv"
OUTPUT_CSV = DATA_DIR / "afghanistan_districts.csv"

# Change this to your actual SSMS server name.
SERVER = os.getenv("WEATHER_SQL_SERVER", "localhost")
DATABASE = os.getenv("WEATHER_SQL_DATABASE", "AfghanistanWeatherOLTP")

EXPECTED_DISTRICTS = 401
EXPECTED_PROVINCES = 34

# ==========================================
# STEP 1: LOAD SOURCE DATA
# ==========================================

with DISTRICTS_JSON.open(
    "r", encoding="utf-8-sig"
) as file:
    districts_data = json.load(file)

if not isinstance(districts_data, list):
    raise ValueError("District JSON must contain a list")

if len(districts_data) != EXPECTED_DISTRICTS:
    raise ValueError(
        f"Expected {EXPECTED_DISTRICTS} districts, "
        f"found {len(districts_data)}"
    )

print("District JSON loaded:", len(districts_data))

# ==========================================
# STEP 2: READ PROVINCE REFERENCE DATA
# ==========================================

with PROVINCES_CSV.open(
    "r", encoding="utf-8-sig", newline=""
) as file:
    reader = csv.DictReader(
        line for line in file
        if not line.startswith("#")
    )
    provinces_data = list(reader)

source_provinces = {}

for province in provinces_data:
    province_id = province["id"].strip()
    province_name = province["name.en"].strip()

    if province_id in source_provinces:
        raise ValueError(
            f"Duplicate province ID: {province_id}"
        )

    source_provinces[province_id] = province_name

if len(source_provinces) != EXPECTED_PROVINCES:
    raise ValueError("Expected 34 source provinces")

# ==========================================
# STEP 3: EXTRACT DISTRICTS
# ==========================================

records = []
seen_ids = set()
seen_names = set()

for item in districts_data:

    district_id = item["id"]
    district_name = item["name"]["en"].strip()

    province_id = item["parent"]["id"]
    province_name = item["parent"]["name"]["en"].strip()

    if item["level"] != 2:
        raise ValueError(
            f"Invalid district level: {district_id}"
        )

    if province_id not in source_provinces:
        raise ValueError(
            f"Unknown province ID: {province_id}"
        )

    if not district_name:
        raise ValueError(
            f"Empty district name: {district_id}"
        )

    if district_id in seen_ids:
        raise ValueError(
            f"Duplicate district ID: {district_id}"
        )

    key = (province_id, district_name.casefold())

    if key in seen_names:
        raise ValueError(
            f"Duplicate district name: {key}"
        )

    seen_ids.add(district_id)
    seen_names.add(key)

    records.append({
        "source_district_id": district_id,
        "source_province_id": province_id,
        "province_name": province_name,
        "district_name": district_name
    })

covered = {
    record["source_province_id"]
    for record in records
}

if len(covered) != EXPECTED_PROVINCES:
    raise ValueError(
        f"Only {len(covered)} provinces covered"
    )

print("Validated districts:", len(records))
print("Covered provinces:", len(covered))

# ==========================================
# STEP 4: CONNECT TO SQL SERVER
# ==========================================

drivers = pyodbc.drivers()

for preferred in [
    "ODBC Driver 18 for SQL Server",
    "ODBC Driver 17 for SQL Server"
]:
    if preferred in drivers:
        driver = preferred
        break
else:
    raise RuntimeError(
        f"No supported SQL Server ODBC driver: {drivers}"
    )

connection = pyodbc.connect(
    f"DRIVER={{{driver}}};"
    f"SERVER={SERVER};"
    f"DATABASE={DATABASE};"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;",
    timeout=15
)

try:
    cursor = connection.cursor()

    cursor.execute("""
        SELECT province_id, province_name
        FROM dbo.Province
    """)

    db_provinces = {
        name.strip().casefold(): province_id
        for province_id, name in cursor.fetchall()
    }

    # ======================================
    # RESOLVE PROVINCE NAMES
    # ======================================

    aliases = {
        "Maidan Wardak": "Wardak",
        "Paktya": "Paktia",
        "Panjsher": "Panjshir",
        "Sar-e-Pul": "Sar-e Pol",
        "Hirat": "Herat",
        "Urozgan": "Uruzgan",
        "Hilmand": "Helmand"
    }

    resolved = []
    unmatched = set()

    for record in records:
        original = record["province_name"]
        normalized = aliases.get(original, original)

        province_id = db_provinces.get(
            normalized.casefold()
        )

        if province_id is None:
            unmatched.add(original)
        else:
            resolved.append((
                record["district_name"],
                province_id
            ))

    if unmatched:
        raise ValueError(
            "Unmatched provinces: "
            + ", ".join(sorted(unmatched))
        )

    if len(resolved) != EXPECTED_DISTRICTS:
        raise ValueError(
            f"Expected {EXPECTED_DISTRICTS} resolved "
            f"districts, got {len(resolved)}"
        )

    print("Resolved districts:", len(resolved))

    # ======================================
    # STEP 5: GENERATE FINAL CSV
    # ======================================

    DATA_DIR.mkdir(parents=True, exist_ok=True)

    with OUTPUT_CSV.open(
        "w", encoding="utf-8-sig", newline=""
    ) as file:

        writer = csv.writer(file)

        writer.writerow([
            "source_district_id",
            "source_province_id",
            "province_name",
            "district_name"
        ])

        for record in records:
            writer.writerow([
                record["source_district_id"],
                record["source_province_id"],
                record["province_name"],
                record["district_name"]
            ])

    print("\nCSV generated:", OUTPUT_CSV)

    # ======================================
    # STEP 6: CHECK EXISTING DISTRICTS
    # ======================================

    cursor.execute("""
        SELECT district_name, province_id
        FROM dbo.District
    """)

    existing = {
        (name.strip().casefold(), province_id)
        for name, province_id in cursor.fetchall()
    }

    new_rows = []

    for district_name, province_id in resolved:

        key = (
            district_name.casefold(),
            province_id
        )

        if key not in existing:
            new_rows.append((
                district_name,
                province_id
            ))
            existing.add(key)

    # ======================================
    # STEP 7: INSERT INTO SQL SERVER
    # ======================================

    try:
        if new_rows:
            cursor.executemany("""
                INSERT INTO dbo.District
                    (district_name, province_id)
                VALUES (?, ?)
            """, new_rows)

        connection.commit()

    except Exception:
        connection.rollback()
        raise

    # ======================================
    # STEP 8: VERIFY IMPORT
    # ======================================

    cursor.execute("""
        SELECT
            COUNT(*) AS TotalDistricts,
            COUNT(DISTINCT province_id)
                AS CoveredProvinces
        FROM dbo.District
    """)

    total, provinces = cursor.fetchone()

    print("\n========== IMPORT RESULTS ==========")
    print("Source districts:", len(records))
    print("Inserted this run:", len(new_rows))
    print("Total SQL districts:", total)
    print("Covered provinces:", provinces)
    print("====================================")

    if total != EXPECTED_DISTRICTS:
        print(
            "WARNING: SQL district count differs "
            "from the 401-record source."
        )

    if provinces != EXPECTED_PROVINCES:
        print(
            "WARNING: Not all 34 provinces "
            "have districts in SQL Server."
        )

finally:
    connection.close()
