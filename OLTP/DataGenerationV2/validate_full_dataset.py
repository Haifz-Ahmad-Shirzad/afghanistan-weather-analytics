import csv
import math
import pyodbc

from collections import Counter
from datetime import datetime
from config import *


# 1. Expected record counts

EXPECTED_STATIONS = 100
EXPECTED_OBSERVATIONS = 4386782
EXPECTED_EVENTS = 925189

HOURS_PER_STATION = 43824

START_TIME = datetime.now()


# 2. Streaming CSV reader

def read_csv(filename):

    with open(
        DATA_DIR / filename,
        "r",
        newline="",
        encoding="utf-8"
    ) as file:

        yield from csv.DictReader(file)


# 3. Helper functions

def to_number(value):

    try:
        number = float(value)

        if math.isfinite(number):
            return number

    except (ValueError, TypeError):
        pass

    return None


def parse_date(value):

    try:
        return datetime.fromisoformat(value)

    except ValueError:
        pass

    try:
        return datetime.strptime(
            value,
            "%d/%m/%Y %H:%M:%S"
        )

    except ValueError:
        return None


def print_issues(title, issues):

    print("\n" + title)
    print("-" * 45)

    for issue, count in sorted(issues.items()):
        print(f"{issue}: {count:,}")


# 4. Read reference data from SQL Server

connection = pyodbc.connect(CONNECTION_STRING)
cursor = connection.cursor()

cursor.execute("SELECT district_id FROM dbo.District")
district_ids = {str(row[0]) for row in cursor.fetchall()}

cursor.execute("SELECT condition_id FROM dbo.WeatherCondition")
condition_ids = {str(row[0]) for row in cursor.fetchall()}

cursor.execute("""
    SELECT event_type_id, event_type_name
    FROM dbo.ExtremeEventType
""")

event_types = {
    str(row[0]): row[1]
    for row in cursor.fetchall()
}

connection.close()

print("Reference data loaded successfully.")


# 5. Validate weather stations

station_ids = set()
station_issues = Counter()

station_count = 0
duplicate_station_ids = 0

for row in read_csv("weather_stations_raw.csv"):

    station_count += 1

    station_id = row["station_id"]

    if station_id in station_ids:
        duplicate_station_ids += 1

    station_ids.add(station_id)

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


station_positions = {
    station_id: index
    for index, station_id in enumerate(sorted(station_ids))
}

print("Weather station validation completed.")


# 6. Allocate compact tracking structures

observation_ids = bytearray(EXPECTED_OBSERVATIONS + 1)

observation_grains = bytearray(
    len(station_ids) * HOURS_PER_STATION
)

# Each bit represents a qualifying extreme event.
# 1 = Extreme Heat
# 2 = Extreme Cold
# 4 = Heavy Rainfall
# 8 = Strong Wind

event_flags = bytearray(EXPECTED_OBSERVATIONS + 1)

# Tracks which measurements can be evaluated.
known_flags = bytearray(EXPECTED_OBSERVATIONS + 1)


# 7. Validate weather observations

observation_count = 0
duplicate_observation_ids = 0
duplicate_observations = 0

observation_issues = Counter()
temperature_units = Counter()

minimum_date = None
maximum_date = None

measures = [
    "temperature",
    "humidity",
    "rainfall",
    "wind_speed",
    "atmospheric_pressure"
]

print("\nValidating weather observations...")

for row in read_csv("weather_observations_raw.csv"):

    observation_count += 1

    observation_id = int(row["observation_id"])

    valid_id = 1 <= observation_id <= EXPECTED_OBSERVATIONS

    if not valid_id:
        observation_issues["InvalidObservationID"] += 1

    elif observation_ids[observation_id]:
        duplicate_observation_ids += 1

    else:
        observation_ids[observation_id] = 1

    unit = row["temperature_unit"]
    temperature_units[unit] += 1

    values = {}

    for measure in measures:

        value = row[measure]
        number = to_number(value)

        values[measure] = number

        if not value.strip():
            observation_issues["MissingMeasurement"] += 1

        elif number is None:
            observation_issues["InvalidNumeric"] += 1

        if value != value.strip():
            observation_issues["ExtraSpaces"] += 1

    temperature = values["temperature"]
    humidity = values["humidity"]
    rainfall = values["rainfall"]
    wind_speed = values["wind_speed"]
    pressure = values["atmospheric_pressure"]

    if humidity is not None and not 0 <= humidity <= 100:
        observation_issues["InvalidHumidity"] += 1

    if rainfall is not None and rainfall < 0:
        observation_issues["NegativeRainfall"] += 1

    if wind_speed is not None and wind_speed < 0:
        observation_issues["NegativeWindSpeed"] += 1

    if pressure is not None and pressure <= 0:
        observation_issues["InvalidPressure"] += 1

    station_id = row["station_id"]

    if station_id not in station_ids:
        observation_issues["InvalidStationID"] += 1

    if row["condition_id"] not in condition_ids:
        observation_issues["InvalidConditionID"] += 1

    # Validate temperature unit

    if unit not in ["C", "F"]:
        observation_issues["InvalidTemperatureUnit"] += 1

    elif unit == "F" and temperature is not None:
        temperature = (temperature - 32) * 5 / 9

    # Validate timestamp

    raw_date = row["observation_datetime"]
    parsed_date = parse_date(raw_date)

    if parsed_date is None:

        observation_issues["InvalidTimestamp"] += 1

    else:

        if "/" in raw_date:
            observation_issues["DifferentDateFormat"] += 1

        valid_period = START_DATE <= parsed_date < END_DATE

        valid_hour = (
            parsed_date.minute == 0
            and parsed_date.second == 0
            and parsed_date.microsecond == 0
        )

        if not valid_period:
            observation_issues["DateOutsidePeriod"] += 1

        if not valid_hour:
            observation_issues["InvalidHourlyGrain"] += 1

        if valid_period:

            if minimum_date is None or parsed_date < minimum_date:
                minimum_date = parsed_date

            if maximum_date is None or parsed_date > maximum_date:
                maximum_date = parsed_date

        # Detect duplicate station-hour combinations

        if valid_period and valid_hour and station_id in station_ids:

            hour_index = int(
                (parsed_date - START_DATE).total_seconds() // 3600
            )

            position = (
                station_positions[station_id] * HOURS_PER_STATION
                + hour_index
            )

            if observation_grains[position]:
                duplicate_observations += 1

            else:
                observation_grains[position] = 1

    # Determine extreme event eligibility

    if valid_id:

        flags = 0
        known = 0

        if temperature is not None and unit in ["C", "F"]:

            known |= 3

            if temperature >= EXTREME_HEAT:
                flags |= 1

            if temperature <= EXTREME_COLD:
                flags |= 2

        if rainfall is not None and rainfall >= 0:

            known |= 4

            if rainfall >= HEAVY_RAINFALL:
                flags |= 4

        if wind_speed is not None and wind_speed >= 0:

            known |= 8

            if wind_speed >= STRONG_WIND:
                flags |= 8

        event_flags[observation_id] = flags
        known_flags[observation_id] = known

    if observation_count % 500000 == 0:

        print(
            f"Validated observations: "
            f"{observation_count:,}"
        )


# 8. Validate extreme weather events

event_ids = bytearray(EXPECTED_EVENTS + 1)

event_grains = bytearray(EXPECTED_OBSERVATIONS + 1)

event_count = 0
duplicate_event_ids = 0
duplicate_events = 0

event_issues = Counter()
event_distribution = Counter()

valid_severity = [
    "Moderate",
    "High",
    "Critical"
]

event_bits = {
    "Extreme Heat": 1,
    "Extreme Cold": 2,
    "Heavy Rainfall": 4,
    "Strong Wind": 8
}

print("\nValidating extreme weather events...")

for row in read_csv("extreme_weather_events_raw.csv"):

    event_count += 1

    event_id = int(row["event_id"])
    observation_id = int(row["observation_id"])

    event_type_id = row["event_type_id"]

    if not 1 <= event_id <= EXPECTED_EVENTS:
        event_issues["InvalidEventID"] += 1

    elif event_ids[event_id]:
        duplicate_event_ids += 1

    else:
        event_ids[event_id] = 1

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

    valid_observation = (
        1 <= observation_id <= EXPECTED_OBSERVATIONS
        and observation_ids[observation_id] == 1
    )

    valid_event_type = event_type_id in event_types

    if not valid_observation:
        event_issues["InvalidObservationID"] += 1

    if not valid_event_type:
        event_issues["InvalidEventTypeID"] += 1

    if valid_event_type:

        event_name = event_types[event_type_id]

        event_distribution[event_name] += 1

        bit = event_bits[event_name]

        # Check event classification against description

        expected_description = event_name + " recorded"

        if row["description"] != expected_description:
            event_issues["DescriptionTypeMismatch"] += 1

        if valid_observation:

            # Detect duplicate observation-event combinations

            if event_grains[observation_id] & bit:
                duplicate_events += 1

            else:
                event_grains[observation_id] |= bit

            # Validate event against raw measurements

            if not known_flags[observation_id] & bit:

                event_issues["UnverifiableClassification"] += 1

            elif not event_flags[observation_id] & bit:

                event_issues["ThresholdMismatch"] += 1

    if event_count % 200000 == 0:

        print(f"Validated events: {event_count:,}")


# 9. Read generation audit files

observation_audit = Counter()

for row in read_csv("generation_audit.csv"):
    observation_audit[row["issue_type"]] += 1

event_audit = Counter()

for row in read_csv("event_generation_audit.csv"):
    event_audit[row["issue_type"]] += 1


# 10. Final validation report

print("\nFULL DATASET VALIDATION REPORT")
print("=" * 50)

print(f"Weather stations: {station_count:,}")
print(f"Weather observations: {observation_count:,}")
print(f"Extreme weather events: {event_count:,}")

print(
    f"Total generated records: "
    f"{station_count + observation_count + event_count:,}"
)

print("\nPRIMARY KEY VALIDATION")

print("Duplicate station IDs:", duplicate_station_ids)
print("Duplicate observation IDs:", duplicate_observation_ids)
print("Duplicate event IDs:", duplicate_event_ids)

print(
    "Missing expected observation IDs:",
    EXPECTED_OBSERVATIONS - sum(observation_ids)
)

print(
    "Missing expected event IDs:",
    EXPECTED_EVENTS - sum(event_ids)
)

print_issues("STATION QUALITY ISSUES", station_issues)

print_issues(
    "OBSERVATION QUALITY ISSUES",
    observation_issues
)

print("\nDuplicate observation grains:", duplicate_observations)

print(
    "Missing valid station-hour combinations:",
    len(observation_grains) - sum(observation_grains)
)

print_issues("TEMPERATURE UNITS", temperature_units)

print("\nDATE COVERAGE")
print("Minimum date:", minimum_date)
print("Maximum date:", maximum_date)

print_issues("EVENT QUALITY ISSUES", event_issues)

print("\nDuplicate valid event grains:", duplicate_events)

print_issues("RAW EVENT DISTRIBUTION", event_distribution)

print_issues("OBSERVATION GENERATION AUDIT", observation_audit)

print_issues("EVENT GENERATION AUDIT", event_audit)

print(
    "\nObservation audit records:",
    sum(observation_audit.values())
)

print(
    "Event audit records:",
    sum(event_audit.values())
)


# 11. Structural validation

checks = {
    "Station count": station_count == EXPECTED_STATIONS,
    "Observation count": observation_count == EXPECTED_OBSERVATIONS,
    "Event count": event_count == EXPECTED_EVENTS,
    "Station primary keys": duplicate_station_ids == 0,
    "Observation primary keys": (
        duplicate_observation_ids == 0
        and sum(observation_ids) == EXPECTED_OBSERVATIONS
    ),
    "Event primary keys": (
        duplicate_event_ids == 0
        and sum(event_ids) == EXPECTED_EVENTS
    ),
    "Observation duplicates": duplicate_observations == 4382,
    "Observation audit count": sum(observation_audit.values()) == 48206,
    "Event audit count": sum(event_audit.values()) == 10094,
    "Fahrenheit records": temperature_units["F"] == 4382,
    "Date coverage": (
        minimum_date == START_DATE
        and maximum_date == datetime(2025, 12, 31, 23)
    )
}

print("\nSTRUCTURAL VALIDATION")
print("=" * 50)

for check, result in checks.items():

    status = "PASS" if result else "FAIL"

    print(f"{check}: {status}")

print("\nExecution time:", datetime.now() - START_TIME)

if all(checks.values()):

    print("\nStructural validation: PASSED")

else:

    print("\nStructural validation: FAILED")

print("Full dataset validation completed.")
