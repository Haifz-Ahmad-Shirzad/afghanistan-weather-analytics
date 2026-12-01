import csv
import pyodbc

from config import *


# Connect to OLTP

connection = pyodbc.connect(CONNECTION_STRING)
cursor = connection.cursor()


# Read original weather stations

cursor.execute("""
    SELECT
        station_id,
        station_name,
        district_id,
        latitude,
        longitude,
        elevation
    FROM dbo.WeatherStation
    ORDER BY station_id
""")

stations = cursor.fetchall()

connection.close()


# Verify record count

if len(stations) != STATION_COUNT:
    raise ValueError("Unexpected station count.")


# Create reference directory

reference_dir = BASE_DIR / "reference"
reference_dir.mkdir(exist_ok=True)

file_path = reference_dir / "weather_stations_reference.csv"


# Export original records

with open(
    file_path,
    "w",
    newline="",
    encoding="utf-8"
) as file:

    writer = csv.writer(file)

    writer.writerow([
        "station_id",
        "station_name",
        "district_id",
        "latitude",
        "longitude",
        "elevation"
    ])

    writer.writerows(stations)


print("Station reference exported successfully.")
print("Total stations:", len(stations))
print("Reference CSV:", file_path)