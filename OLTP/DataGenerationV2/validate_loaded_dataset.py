import csv
import pyodbc

from datetime import datetime
from itertools import zip_longest
from config import *

START_TIME = datetime.now()

BATCH_SIZE = 10000


# Convert CSV values to SQL-compatible values

def convert_value(value, column):

    if column.endswith("_id"):
        return int(value)

    if value == "":
        return None

    return value


# Compare CSV records with SQL Server records

def validate_table(cursor, table, filename, primary_key):

    print(f"\nValidating {table}...")

    checked = 0
    mismatches = 0

    with open(
        DATA_DIR / filename,
        "r",
        encoding="utf-8",
        newline=""
    ) as file:

        reader = csv.DictReader(file)

        columns = reader.fieldnames

        column_list = ", ".join(
            f"[{column}]" for column in columns
        )

        cursor.execute(f"""
            SELECT {column_list}
            FROM dbo.{table}
            ORDER BY {primary_key}
        """)

        for csv_row, sql_row in zip_longest(
            reader, cursor
        ):

            checked += 1

            if csv_row is None or sql_row is None:

                mismatches += 1
                continue

            expected = tuple(
                convert_value(csv_row[column], column)
                for column in columns
            )

            actual = tuple(sql_row)

            if expected != actual:

                mismatches += 1

                if mismatches <= 5:

                    print("Mismatch detected:")
                    print("CSV:", expected)
                    print("SQL:", actual)

            if checked % 500000 == 0:

                print(f"Checked: {checked:,}")

    print(f"Records checked: {checked:,}")
    print(f"Mismatches: {mismatches:,}")

    if mismatches == 0:
        print("Content validation: PASS")
    else:
        print("Content validation: FAIL")

    return checked, mismatches


# Connect to SQL Server

connection = pyodbc.connect(CONNECTION_STRING)

cursor = connection.cursor()

cursor.arraysize = BATCH_SIZE

total_checked = 0
total_mismatches = 0

tables = [
    (
        "WeatherStation",
        "weather_stations_raw.csv",
        "station_id"
    ),
    (
        "WeatherObservation",
        "weather_observations_raw.csv",
        "observation_id"
    ),
    (
        "ExtremeWeatherEvent",
        "extreme_weather_events_raw.csv",
        "event_id"
    )
]

try:

    print("OLTP V2 CONTENT VALIDATION")
    print("=" * 50)

    for table, filename, primary_key in tables:

        checked, mismatches = validate_table(
            cursor,
            table,
            filename,
            primary_key
        )

        total_checked += checked
        total_mismatches += mismatches

    print("\nFINAL CONTENT VALIDATION")
    print("=" * 50)

    print(f"Total checked: {total_checked:,}")
    print(f"Total mismatches: {total_mismatches:,}")

    if (
        total_mismatches == 0
        and total_checked == 5312071
    ):
        print("Final content validation: PASSED")
    else:
        print("Final content validation: FAILED")

    print("Execution time:", datetime.now() - START_TIME)

finally:

    cursor.close()
    connection.close()
