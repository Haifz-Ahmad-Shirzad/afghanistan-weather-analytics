import csv
import pyodbc

from config import *

reference_file = (
    BASE_DIR
    / "reference"
    / "weather_stations_reference.csv"
)

connection = pyodbc.connect(CONNECTION_STRING)

try:
    cursor = connection.cursor()

    cursor.execute("""
        SELECT district_id, district_name
        FROM dbo.District
    """)

    districts = dict(cursor.fetchall())

    total = 0
    matched = 0
    mismatches = []

    with reference_file.open(
        "r",
        encoding="utf-8-sig",
        newline=""
    ) as file:

        reader = csv.DictReader(file)

        for row in reader:

            total += 1

            station_id = int(row["station_id"])
            district_id = int(row["district_id"])

            expected_name = row["station_name"].split("-", 3)[3]

            actual_name = districts.get(district_id)

            if (
                actual_name is not None
                and actual_name.strip().casefold()
                == expected_name.strip().casefold()
            ):
                matched += 1

            else:
                mismatches.append((
                    station_id,
                    district_id,
                    expected_name,
                    actual_name
                ))

    print("\nREFERENCE MAPPING VALIDATION")
    print("=" * 50)

    print("Total stations:", total)
    print("Matched districts:", matched)
    print("Mismatched districts:", len(mismatches))

    for mismatch in mismatches:
        print(mismatch)

    if total == STATION_COUNT and not mismatches:
        print("Validation: PASSED")
    else:
        raise ValueError("Reference mapping failed.")

finally:
    connection.close()