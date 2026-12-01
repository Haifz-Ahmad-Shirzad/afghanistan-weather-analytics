import csv
import random
import pyodbc

from collections import Counter
from faker import Faker
from config import *

fake = Faker()
Faker.seed(SEED)
random.seed(SEED)


# 1. Read event types from SQL Server

connection = pyodbc.connect(CONNECTION_STRING)
cursor = connection.cursor()

cursor.execute("""
    SELECT event_type_name, event_type_id
    FROM dbo.ExtremeEventType
""")

event_types = dict(cursor.fetchall())

connection.close()


# 2. Define file locations

source = DATA_DIR / "event_candidates.csv"

output = DATA_DIR / "extreme_weather_events_raw.csv"

audit_output = DATA_DIR / "event_generation_audit.csv"


# 3. Determine severity

def get_severity(event_type, value):

    if event_type == "Extreme Heat":
        if value >= 50:
            return "Critical"
        elif value > 47:
            return "High"

    elif event_type == "Extreme Cold":
        if value <= -32:
            return "Critical"
        elif value < -28:
            return "High"

    elif event_type == "Heavy Rainfall":
        if value >= 19:
            return "Critical"
        elif value >= 17:
            return "High"

    elif event_type == "Strong Wind":
        if value >= 58:
            return "Critical"
        elif value >= 54:
            return "High"

    return "Moderate"


# 4. Define possible data quality issues

issues = [
    "MissingSeverity",
    "UppercaseSeverity",
    "ExtraSpaces",
    "AlternativeSeverity",
    "InvalidSeverity",
    "InvalidObservationID",
    "InvalidEventTypeID",
    "IncorrectClassification"
]

total = 0
dirty_count = 0
duplicate_count = 0

event_counts = Counter()
issue_counts = Counter()

duplicates = []


# 5. Generate extreme weather events

with (
    open(source, "r", newline="", encoding="utf-8") as infile,
    open(output, "w", newline="", encoding="utf-8") as outfile,
    open(audit_output, "w", newline="", encoding="utf-8") as audit
):

    reader = csv.DictReader(infile)
    writer = csv.writer(outfile)
    audit_writer = csv.writer(audit)

    writer.writerow([
        "event_id",
        "observation_id",
        "event_type_id",
        "severity_level",
        "description"
    ])

    audit_writer.writerow([
        "event_id",
        "issue_type"
    ])

    for record in reader:

        observation_id = int(record["observation_id"])

        temperature = float(record["temperature"])
        rainfall = float(record["rainfall"])
        wind_speed = float(record["wind_speed"])

        events = []

        if temperature >= EXTREME_HEAT:
            events.append(("Extreme Heat", temperature))

        if temperature <= EXTREME_COLD:
            events.append(("Extreme Cold", temperature))

        if rainfall >= HEAVY_RAINFALL:
            events.append(("Heavy Rainfall", rainfall))

        if wind_speed >= STRONG_WIND:
            events.append(("Strong Wind", wind_speed))

        for event_type, value in events:

            total += 1

            event_counts[event_type] += 1

            severity = get_severity(event_type, value)

            row = [
                total,
                observation_id,
                event_types[event_type],
                severity,
                event_type + " recorded"
            ]

            # 6. Introduce imperfect data

            if random.random() < DIRTY_DATA_RATE:

                issue = fake.random_element(issues)

                if issue == "MissingSeverity":
                    row[3] = None

                elif issue == "UppercaseSeverity":
                    row[3] = severity.upper()

                elif issue == "ExtraSpaces":
                    row[3] = "  " + severity + "  "

                elif issue == "AlternativeSeverity":
                    row[3] = {
                        "Moderate": "Medium",
                        "High": "Severe",
                        "Critical": "Extreme"
                    }[severity]

                elif issue == "InvalidSeverity":
                    row[3] = "Unknown"

                elif issue == "InvalidObservationID":
                    row[1] = -1

                elif issue == "InvalidEventTypeID":
                    row[2] = -1

                elif issue == "IncorrectClassification":

                    alternatives = [
                        name for name in event_types
                        if name != event_type
                    ]

                    wrong_type = random.choice(alternatives)

                    row[2] = event_types[wrong_type]

                dirty_count += 1
                issue_counts[issue] += 1

                audit_writer.writerow([
                    total,
                    issue
                ])

            # 7. Select additional duplicates

            elif random.random() < DUPLICATE_RATE:

                duplicates.append(row.copy())

            writer.writerow(row)

    # 8. Append duplicate events

    for row in duplicates:

        duplicate_count += 1

        row[0] = total + duplicate_count

        writer.writerow(row)

        audit_writer.writerow([
            row[0],
            "DuplicateEvent"
        ])


# 9. Generation report

print("\nGeneration completed successfully.")
print("Test mode:", TEST_MODE)

print("\nExtreme weather event distribution:")

for event_type, count in event_counts.items():
    print(event_type, ":", count)

print("\nData quality issues:")

for issue, count in issue_counts.items():
    print(issue, ":", count)

print("\nBaseline events:", total)
print("Imperfect events:", dirty_count)
print("Duplicate events:", duplicate_count)
print("Total generated events:", total + duplicate_count)

print("\nEvent CSV:", output)
print("Audit CSV:", audit_output)
