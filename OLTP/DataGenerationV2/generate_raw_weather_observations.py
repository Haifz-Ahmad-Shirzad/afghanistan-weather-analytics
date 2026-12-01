import csv
import random
import pyodbc

from datetime import timedelta
from faker import Faker
from config import *

fake = Faker()
Faker.seed(SEED)
random.seed(SEED)


# 1. Read reference data from SQL Server

connection = pyodbc.connect(CONNECTION_STRING)
cursor = connection.cursor()

cursor.execute("""
    SELECT
        s.station_id,
        s.elevation,
        p.province_name
    FROM dbo.WeatherStation s
    JOIN dbo.District d
        ON s.district_id = d.district_id
    JOIN dbo.Province p
        ON d.province_id = p.province_id
    ORDER BY s.station_id
""")

stations = cursor.fetchall()

cursor.execute("""
    SELECT condition_name, condition_id
    FROM dbo.WeatherCondition
""")

conditions = dict(cursor.fetchall())

connection.close()

if len(stations) != STATION_COUNT:
    raise ValueError("Unexpected station count")


# 2. Configure dataset size

total = (
    TEST_RECORD_COUNT
    if TEST_MODE
    else TOTAL_OBSERVATIONS
)

dirty_count = round(total * DIRTY_DATA_RATE)
duplicate_count = round(total * DUPLICATE_RATE)

hours_per_station = (
    (END_DATE - START_DATE).days * 24
)


# 3. Define data quality issues

issues = {
    "MissingMeasurement": 20,
    "InvalidHumidity": 10,
    "NegativeRainfall": 10,
    "NegativeWindSpeed": 5,
    "InvalidNumeric": 10,
    "DifferentDateFormat": 15,
    "InvalidTimestamp": 5,
    "MixedTemperatureUnit": 10,
    "InvalidReference": 5,
    "ExtraSpaces": 10
}

issue_labels = []

for name, weight in issues.items():

    count = dirty_count * weight // 100

    issue_labels.extend([name] * count)

# Ensure the exact target number
while len(issue_labels) < dirty_count:
    issue_labels.append("MissingMeasurement")

random.shuffle(issue_labels)

dirty_positions = random.sample(
    range(total),
    dirty_count
)

dirty_map = dict(
    zip(dirty_positions, issue_labels)
)

duplicate_positions = set()

while len(duplicate_positions) < duplicate_count:

    position = random.randrange(total)

    if position not in dirty_map:
        duplicate_positions.add(position)


# 4. Prepare output files

output = DATA_DIR / "weather_observations_raw.csv"

audit_output = DATA_DIR / "generation_audit.csv"

event_output = DATA_DIR / "event_candidates.csv"

duplicates = []

headers = [
    "observation_id",
    "station_id",
    "observation_datetime",
    "temperature",
    "humidity",
    "rainfall",
    "wind_speed",
    "atmospheric_pressure",
    "condition_id",
    "temperature_unit"
]


# 5. Generate weather observations

with (
    open(output, "w", newline="", encoding="utf-8") as file,
    open(audit_output, "w", newline="", encoding="utf-8") as audit,
    open(event_output, "w", newline="", encoding="utf-8") as events
):

    writer = csv.writer(file)
    audit_writer = csv.writer(audit)
    event_writer = csv.writer(events)

    writer.writerow(headers)

    audit_writer.writerow([
        "observation_id",
        "issue_type"
    ])

    event_writer.writerow([
        "observation_id",
        "temperature",
        "rainfall",
        "wind_speed"
    ])

    for i in range(total):

        # Spread test records across stations and years
        position = i * TOTAL_OBSERVATIONS // total

        station_index = position // hours_per_station
        hour_index = position % hours_per_station

        station_id, elevation, province = (
            stations[station_index]
        )

        dt = START_DATE + timedelta(hours=hour_index)

        observation_id = i + 1

        elevation = float(elevation or 0)

        # Generate temperature
        temperature = (
            MONTHLY_TEMPERATURES[dt.month - 1]
            - elevation * 0.006
        )

        if 10 <= dt.hour <= 17:
            temperature += 5
        else:
            temperature -= 3

        temperature += (
            fake.random_int(-700, 700) / 100
        )

        # Regional temperature variation
        if province in [
            "Kandahar", "Helmand",
            "Nimroz", "Farah"
        ]:
            temperature += 6

        # Occasional synthetic heatwaves
        if (
            dt.month in [6, 7, 8]
            and random.random() < 0.02
        ):
            temperature += 12

        temperature = round(
            max(-40, min(55, temperature)), 2
        )

        # Generate remaining measures
        humidity = fake.random_int(2000, 9500) / 100

        wind_speed = fake.random_int(0, 6000) / 100

        pressure = fake.random_int(90000, 103000) / 100

        rainfall = 0.0

        if random.random() < 0.15:
            rainfall = fake.random_int(10, 2000) / 100

        # Determine weather condition
        if rainfall >= 10:
            condition = "Heavy Rain"

        elif rainfall > 0 and temperature <= 0:
            condition = "Snowy"

        elif rainfall > 0:
            condition = "Rainy"

        elif wind_speed >= 55:
            condition = "Stormy"

        elif humidity >= 90:
            condition = "Foggy"

        else:
            condition = fake.random_element([
                "Clear",
                "Partly Cloudy",
                "Cloudy"
            ])

        condition_id = conditions[condition]

        # Preserve event candidates before corruption
        if (
            temperature >= EXTREME_HEAT
            or temperature <= EXTREME_COLD
            or rainfall >= HEAVY_RAINFALL
            or wind_speed >= STRONG_WIND
        ):

            event_writer.writerow([
                observation_id,
                temperature,
                rainfall,
                wind_speed
            ])

        row = [
            observation_id,
            station_id,
            dt.strftime("%Y-%m-%d %H:%M:%S"),
            temperature,
            humidity,
            rainfall,
            wind_speed,
            pressure,
            condition_id,
            "C"
        ]

        # 6. Introduce data quality issues

        issue = dirty_map.get(i)

        if issue == "MissingMeasurement":
            row[random.choice([3, 4, 5, 6, 7])] = None

        elif issue == "InvalidHumidity":
            row[4] = 150

        elif issue == "NegativeRainfall":
            row[5] = -5

        elif issue == "NegativeWindSpeed":
            row[6] = -20

        elif issue == "InvalidNumeric":
            row[random.choice([3, 4, 5, 6, 7])] = "Unknown"

        elif issue == "DifferentDateFormat":
            row[2] = dt.strftime("%d/%m/%Y %H:%M:%S")

        elif issue == "InvalidTimestamp":
            row[2] = "Invalid Date"

        elif issue == "MixedTemperatureUnit":
            row[3] = round(temperature * 9 / 5 + 32, 2)
            row[9] = "F"

        elif issue == "InvalidReference":

            if random.choice([True, False]):
                row[1] = -1
            else:
                row[8] = -1

        elif issue == "ExtraSpaces":
            row[3] = f"  {temperature}  "

        if issue:
            audit_writer.writerow([
                observation_id,
                issue
            ])

        writer.writerow(row)

        # 7. Collect duplicate observations

        if i in duplicate_positions:
            duplicates.append(row.copy())

        if (i + 1) % 100000 == 0:
            print("Generated:", i + 1)

    # 8. Append duplicate observations

    for number, row in enumerate(duplicates, start=1):

        # Unique primary key but duplicate business grain
        row[0] = total + number

        writer.writerow(row)

        audit_writer.writerow([
            row[0],
            "DuplicateObservation"
        ])


# 9. Generation report

print("\nGeneration completed successfully.")
print("Test mode:", TEST_MODE)
print("Baseline observations:", total)
print("Imperfect observations:", dirty_count)
print("Duplicate observations:", duplicate_count)
print("Total generated observations:", total + duplicate_count)

print("Observation CSV:", output)
print("Audit CSV:", audit_output)
print("Event candidates CSV:", event_output)
