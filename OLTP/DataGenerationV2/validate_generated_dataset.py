import csv
import pyodbc

from collections import Counter
from datetime import datetime
from config import *


# 1. Read CSV files

def read_csv(filename):

    with open(
        DATA_DIR / filename,
        "r",
        newline="",
        encoding="utf-8"
    ) as file:

        return list(csv.DictReader(file))


stations = read_csv("weather_stations_raw.csv")

observations = read_csv("weather_observations_raw.csv")

events = read_csv("extreme_weather_events_raw.csv")


# 2. Read valid reference IDs

connection = pyodbc.connect(CONNECTION_STRING)
cursor = connection.cursor()

cursor.execute("SELECT district_id FROM dbo.District")
district_ids = {str(row[0]) for row in cursor.fetchall()}

cursor.execute("SELECT condition_id FROM dbo.WeatherCondition")
condition_ids = {str(row[0]) for row in cursor.fetchall()}

cursor.execute("SELECT event_type_id FROM dbo.ExtremeEventType")
event_type_ids = {str(row[0]) for row in cursor.fetchall()}

connection.close()


# 3. Helper functions

def to_number(value):

    try:
        return float(value)

    except (ValueError, TypeError):
        return None


def parse_date(value):

    formats = [
        "%Y-%m-%d %H:%M:%S",
        "%d/%m/%Y %H:%M:%S"
    ]

    for date_format in formats:

        try:
            return datetime.strptime(value, date_format)

        except ValueError:
            continue

    return None


# 4. Validate weather stations

station_ids = {
    row["station_id"] for row in stations
}

station_issues = Counter()

for row in stations:

    name = row["station_name"]

    if name != name.strip():
        station_issues["ExtraSpaces"] += 1

    if name.isupper():
        station_issues["UppercaseName"] += 1

    if row["district_id"] not in district_ids:
        station_issues["InvalidDistrict"] += 1

    latitude = to_number(row["latitude"])
    longitude = to_number(row["longitude"])

    if not row["latitude"].strip():
        station_issues["MissingLatitude"] += 1

    elif latitude is None or not -90 <= latitude <= 90:
        station_issues["InvalidLatitude"] += 1

    if longitude is None or not -180 <= longitude <= 180:
        station_issues["InvalidLongitude"] += 1

    elevation = row["elevation"]

    if elevation.endswith(" m"):
        station_issues["ElevationWithUnit"] += 1

    elif to_number(elevation) is None:
        station_issues["InvalidElevation"] += 1


# 5. Validate weather observations

observation_ids = {
    row["observation_id"] for row in observations
}

observation_issues = Counter()

observation_grains = Counter()

temperature_units = Counter()

measures = [
    "temperature",
    "humidity",
    "rainfall",
    "wind_speed",
    "atmospheric_pressure"
]

for row in observations:

    temperature_units[row["temperature_unit"]] += 1

    for measure in measures:

        value = row[measure]

        if not value.strip():
            observation_issues["MissingMeasurement"] += 1

        elif to_number(value) is None:
            observation_issues["InvalidNumeric"] += 1

        if value != value.strip():
            observation_issues["ExtraSpaces"] += 1

    humidity = to_number(row["humidity"])
    rainfall = to_number(row["rainfall"])
    wind_speed = to_number(row["wind_speed"])
    pressure = to_number(row["atmospheric_pressure"])

    if humidity is not None and not 0 <= humidity <= 100:
        observation_issues["InvalidHumidity"] += 1

    if rainfall is not None and rainfall < 0:
        observation_issues["NegativeRainfall"] += 1

    if wind_speed is not None and wind_speed < 0:
        observation_issues["NegativeWindSpeed"] += 1

    if pressure is not None and pressure <= 0:
        observation_issues["InvalidPressure"] += 1

    if row["station_id"] not in station_ids:
        observation_issues["InvalidStationID"] += 1

    if row["condition_id"] not in condition_ids:
        observation_issues["InvalidConditionID"] += 1

    raw_date = row["observation_datetime"]

    parsed_date = parse_date(raw_date)

    if parsed_date is None:
        observation_issues["InvalidTimestamp"] += 1

    else:

        if "/" in raw_date:
            observation_issues["DifferentDateFormat"] += 1

        if not START_DATE <= parsed_date < END_DATE:
            observation_issues["DateOutsidePeriod"] += 1

        if parsed_date.minute != 0 or parsed_date.second != 0:
            observation_issues["InvalidHourlyGrain"] += 1

        grain = (
            row["station_id"],
            parsed_date
        )

        observation_grains[grain] += 1


duplicate_observations = sum(
    count - 1
    for count in observation_grains.values()
    if count > 1
)


# 6. Validate extreme weather events

event_ids = {
    row["event_id"] for row in events
}

event_issues = Counter()

event_grains = Counter()

valid_severity = [
    "Moderate",
    "High",
    "Critical"
]

for row in events:

    severity = row["severity_level"]

    if not severity.strip():
        event_issues["MissingSeverity"] += 1

    elif severity != severity.strip():
        event_issues["ExtraSpaces"] += 1

    elif severity.isupper():
        event_issues["UppercaseSeverity"] += 1

    elif severity in ["Medium", "Severe", "Extreme"]:
        event_issues["AlternativeSeverity"] += 1

    elif severity not in valid_severity:
        event_issues["InvalidSeverity"] += 1

    if row["observation_id"] not in observation_ids:
        event_issues["InvalidObservationID"] += 1

    if row["event_type_id"] not in event_type_ids:
        event_issues["InvalidEventTypeID"] += 1

    grain = (
        row["observation_id"],
        row["event_type_id"]
    )

    event_grains[grain] += 1


duplicate_events = sum(
    count - 1
    for count in event_grains.values()
    if count > 1
)


# 7. Print validation report

def print_issues(title, issues):

    print("\n" + title)
    print("-" * 40)

    for issue, count in sorted(issues.items()):
        print(f"{issue}: {count}")


print("\nDATASET VALIDATION REPORT")
print("=" * 40)

print("\nWeather stations:", len(stations))
print("Weather observations:", len(observations))
print("Extreme weather events:", len(events))

print("\nPRIMARY KEY VALIDATION")

print("Duplicate station IDs:",
      len(stations) - len(station_ids))

print("Duplicate observation IDs:",
      len(observations) - len(observation_ids))

print("Duplicate event IDs:",
      len(events) - len(event_ids))

print_issues("STATION QUALITY ISSUES", station_issues)

print_issues(
    "OBSERVATION QUALITY ISSUES",
    observation_issues
)

print("\nDuplicate observation grains:",
      duplicate_observations)

print_issues("TEMPERATURE UNITS", temperature_units)

print_issues("EVENT QUALITY ISSUES", event_issues)

print("\nDuplicate event grains:", duplicate_events)

print("\nValidation completed.")
