import csv
import pyodbc

from datetime import datetime
from config import *


# ==========================================
# 1. LOADING CONFIGURATION
# ==========================================

BATCH_SIZE = 10000

EXPECTED_COUNTS = {
    "Province": 34,
    "District": 401,
    "WeatherCondition": 8,
    "ExtremeEventType": 4,
    "WeatherStation": 100,
    "WeatherObservation": 4386782,
    "ExtremeWeatherEvent": 925189
}

INITIAL_COUNTS = {
    "Province": 34,
    "District": 401,
    "WeatherCondition": 8,
    "ExtremeEventType": 4,
    "WeatherStation": 0,
    "WeatherObservation": 0,
    "ExtremeWeatherEvent": 0
}

START_TIME = datetime.now()


# ==========================================
# 2. HELPER FUNCTIONS
# ==========================================

def nullable(value):

    if value is None or value == "":
        return None

    return value


def nullable_int(value):

    if value is None or value == "":
        return None

    return int(value)


def get_count(cursor, table):

    cursor.execute(
        f"SELECT COUNT_BIG(*) FROM dbo.{table}"
    )

    return cursor.fetchone()[0]


# ==========================================
# 3. CSV ROW CONVERSION
# ==========================================

def station_row(row):

    return (
        int(row["station_id"]),
        nullable(row["station_name"]),
        nullable_int(row["district_id"]),
        nullable(row["latitude"]),
        nullable(row["longitude"]),
        nullable(row["elevation"])
    )


def observation_row(row):

    return (
        int(row["observation_id"]),
        nullable_int(row["station_id"]),
        nullable(row["observation_datetime"]),
        nullable(row["temperature"]),
        nullable(row["humidity"]),
        nullable(row["rainfall"]),
        nullable(row["wind_speed"]),
        nullable(row["atmospheric_pressure"]),
        nullable_int(row["condition_id"]),
        nullable(row["temperature_unit"])
    )


def event_row(row):

    return (
        int(row["event_id"]),
        nullable_int(row["observation_id"]),
        nullable_int(row["event_type_id"]),
        nullable(row["severity_level"]),
        nullable(row["description"])
    )


# ==========================================
# 4. BATCH LOADING FUNCTION
# ==========================================

def load_csv(
    cursor,
    table,
    filename,
    insert_sql,
    convert_row
):

    print(f"\nLoading {table}...")

    cursor.execute(
        f"SET IDENTITY_INSERT dbo.{table} ON"
    )

    batch = []
    total = 0

    with open(
        DATA_DIR / filename,
        "r",
        newline="",
        encoding="utf-8-sig"
    ) as file:

        reader = csv.DictReader(file)

        for row in reader:

            batch.append(convert_row(row))

            if len(batch) == BATCH_SIZE:

                cursor.executemany(
                    insert_sql,
                    batch
                )

                total += len(batch)

                batch.clear()

                if total % 100000 == 0:
                    print(f"Inserted: {total:,}")

        if batch:

            cursor.executemany(
                insert_sql,
                batch
            )

            total += len(batch)

    cursor.execute(
        f"SET IDENTITY_INSERT dbo.{table} OFF"
    )

    if total != EXPECTED_COUNTS[table]:

        raise ValueError(
            f"Unexpected record count "
            f"for {table}: {total}"
        )

    print(f"{table} loaded: {total:,}")

    return total


# ==========================================
# 5. SQL INSERT STATEMENTS
# ==========================================

station_sql = """
INSERT INTO dbo.WeatherStation
(
    station_id,
    station_name,
    district_id,
    latitude,
    longitude,
    elevation
)
VALUES (?, ?, ?, ?, ?, ?)
"""


observation_sql = """
INSERT INTO dbo.WeatherObservation
(
    observation_id,
    station_id,
    observation_datetime,
    temperature,
    humidity,
    rainfall,
    wind_speed,
    atmospheric_pressure,
    condition_id,
    temperature_unit
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
"""


event_sql = """
INSERT INTO dbo.ExtremeWeatherEvent
(
    event_id,
    observation_id,
    event_type_id,
    severity_level,
    description
)
VALUES (?, ?, ?, ?, ?)
"""


# ==========================================
# 6. VERIFY DATASET FILES
# ==========================================

if TEST_MODE:
    raise ValueError(
        "Full generation mode is required."
    )

required_files = [
    "weather_stations_raw.csv",
    "weather_observations_raw.csv",
    "extreme_weather_events_raw.csv"
]

for filename in required_files:

    file_path = DATA_DIR / filename

    if not file_path.is_file():
        raise FileNotFoundError(file_path)

    if file_path.stat().st_size == 0:
        raise ValueError(
            f"Empty file: {filename}"
        )

    print(f"Verified file: {filename}")


# ==========================================
# 7. USER CONFIRMATION
# ==========================================

print("\nOLTP V2 DATA LOADING")
print("=" * 50)

print("Database:", DATABASE)

print(
    "Raw datasets will be inserted "
    "into empty destination tables."
)

print(
    "All intentional data quality issues "
    "will be preserved."
)

print(
    "No existing records will be deleted."
)

confirmation = input(
    "Type LOAD_V2 to continue: "
)

if confirmation != "LOAD_V2":

    print("Loading cancelled.")

    raise SystemExit(0)


# ==========================================
# 8. CONNECT TO SQL SERVER
# ==========================================

connection = pyodbc.connect(
    CONNECTION_STRING,
    autocommit=False
)

cursor = connection.cursor()

cursor.fast_executemany = True


try:

    cursor.execute("SET XACT_ABORT ON")

    cursor.execute("SELECT DB_NAME()")

    actual_database = cursor.fetchone()[0]

    if actual_database != DATABASE:

        raise ValueError(
            "Incorrect target database."
        )


    # ======================================
    # 9. VERIFY INITIAL RECORD COUNTS
    # ======================================

    print("\nVerifying initial records...")

    for table, expected in INITIAL_COUNTS.items():

        actual = get_count(cursor, table)

        print(f"{table}: {actual:,}")

        if actual != expected:

            raise ValueError(
                f"Unexpected initial count "
                f"for {table}. "
                f"Expected: {expected}, "
                f"Actual: {actual}"
            )


    # ======================================
    # 10. VERIFY RELAXED CONSTRAINTS
    # ======================================

    cursor.execute("""
        SELECT COUNT(*)
        FROM sys.objects
        WHERE type IN ('FK', 'UQ', 'C')
        AND parent_object_id IN
        (
            OBJECT_ID('dbo.WeatherStation'),
            OBJECT_ID('dbo.WeatherObservation'),
            OBJECT_ID('dbo.ExtremeWeatherEvent')
        )
    """)

    if cursor.fetchone()[0] != 0:

        raise ValueError(
            "Unexpected strict constraints found."
        )

    cursor.execute("""
        SELECT COUNT(*)
        FROM sys.indexes
        WHERE is_unique = 1
        AND is_primary_key = 0
        AND object_id IN
        (
            OBJECT_ID('dbo.WeatherStation'),
            OBJECT_ID('dbo.WeatherObservation'),
            OBJECT_ID('dbo.ExtremeWeatherEvent')
        )
    """)

    if cursor.fetchone()[0] != 0:

        raise ValueError(
            "Unexpected unique indexes found."
        )

    print("Initial record counts verified.")
    print("Relaxed constraints verified.")
    print("Destination tables are empty.")


    # ======================================
    # 11. LOAD WEATHER STATIONS
    # ======================================

    load_csv(
        cursor,
        "WeatherStation",
        "weather_stations_raw.csv",
        station_sql,
        station_row
    )


    # ======================================
    # 12. LOAD WEATHER OBSERVATIONS
    # ======================================

    load_csv(
        cursor,
        "WeatherObservation",
        "weather_observations_raw.csv",
        observation_sql,
        observation_row
    )


    # ======================================
    # 13. LOAD EXTREME WEATHER EVENTS
    # ======================================

    load_csv(
        cursor,
        "ExtremeWeatherEvent",
        "extreme_weather_events_raw.csv",
        event_sql,
        event_row
    )


    # ======================================
    # 14. VALIDATE LOADED RECORD COUNTS
    # ======================================

    print("\nFINAL RECORD COUNT VALIDATION")
    print("=" * 50)

    total_records = 0

    for table, expected in EXPECTED_COUNTS.items():

        actual = get_count(cursor, table)

        if actual != expected:

            raise ValueError(
                f"Record count mismatch: {table}. "
                f"Expected: {expected}, "
                f"Actual: {actual}"
            )

        print(f"{table}: {actual:,} - PASS")

        total_records += actual


    # ======================================
    # 15. COMMIT TRANSACTION
    # ======================================

    connection.commit()

    print("\nTransaction committed successfully.")

    print(
        f"Total OLTP records: {total_records:,}"
    )

    print(
        "Execution time:",
        datetime.now() - START_TIME
    )

    print(
        "\nOLTP V2 loading completed successfully."
    )


# ==========================================
# 16. ERROR HANDLING
# ==========================================

except BaseException:

    print("\nLoading interrupted or failed.")

    print("Rolling back transaction...")

    connection.rollback()

    print("Transaction rolled back successfully.")

    raise


finally:

    cursor.close()

    connection.close()