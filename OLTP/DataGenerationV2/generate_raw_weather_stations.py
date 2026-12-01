import csv
import random
import pyodbc

from config import (
    CONNECTION_STRING,
    DATA_DIR,
    STATION_COUNT,
    SEED
)

random.seed(SEED)

# 1. Connect to SQL Server
connection = pyodbc.connect(CONNECTION_STRING)
cursor = connection.cursor()

# 2. Read existing weather stations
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

stations = [list(row) for row in cursor.fetchall()]

connection.close()

# 3. Validate station count
if len(stations) != STATION_COUNT:
    raise ValueError("Unexpected weather station count")

# 4. Select 25 different stations
selected = random.sample(range(len(stations)), 25)

# 5. Introduce controlled data quality issues

# Extra spaces
for i in selected[0:5]:
    stations[i][1] = "  " + stations[i][1] + "  "

# Inconsistent capitalization
for i in selected[5:10]:
    stations[i][1] = stations[i][1].upper()

# Missing latitude
for i in selected[10:13]:
    stations[i][3] = None

# Invalid latitude
for i in selected[13:16]:
    stations[i][3] = "125.50"

# Invalid longitude
for i in selected[16:19]:
    stations[i][4] = "250.75"

# Invalid numeric format
for i in selected[19:22]:
    stations[i][5] = "Unknown"

# Elevation with measurement unit
for i in selected[22:25]:
    stations[i][5] = str(stations[i][5]) + " m"

# 6. Export raw CSV
output = DATA_DIR / "weather_stations_raw.csv"

with open(output, "w", newline="", encoding="utf-8") as file:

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

# 7. Generation report
print("CSV generated:", output)
print("Total stations:", len(stations))
print("Selected imperfect stations:", len(selected))
print("Unmodified stations:", len(stations) - len(selected))
print("Generation completed successfully.")
