import os
from datetime import datetime
from pathlib import Path

# Database connection
SERVER = os.getenv("WEATHER_SQL_SERVER", "localhost")
DATABASE = os.getenv("WEATHER_SQL_DATABASE", "AfghanistanWeatherOLTP")
DRIVER = os.getenv("WEATHER_SQL_DRIVER", "ODBC Driver 17 for SQL Server")

CONNECTION_STRING = (
    f"DRIVER={{{DRIVER}}};"
    f"SERVER={SERVER};"
    f"DATABASE={DATABASE};"
    "Trusted_Connection=yes;"
)

# File locations
BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"

DATA_DIR.mkdir(exist_ok=True)

# Reproducibility
SEED = 42

# Geography
PROVINCE_COUNT = 34
DISTRICT_COUNT = 401
STATION_COUNT = 100

# Dataset period
START_DATE = datetime(2021, 1, 1)
END_DATE = datetime(2026, 1, 1)

TOTAL_OBSERVATIONS = (
    (END_DATE - START_DATE).days
    * 24
    * STATION_COUNT
)

# Testing
TEST_MODE = False
TEST_RECORD_COUNT = 10000

# Data quality
DIRTY_DATA_RATE = 0.01
DUPLICATE_RATE = 0.001

# Monthly baseline temperatures
MONTHLY_TEMPERATURES = [
    0, 3, 10, 17, 23, 29,
    32, 30, 24, 17, 9, 3
]

# Extreme weather business rules
EXTREME_HEAT = 45
EXTREME_COLD = -25
HEAVY_RAINFALL = 15
STRONG_WIND = 50

# Test configuration
if __name__ == "__main__":
    print("Database:", DATABASE)
    print("Weather stations:", STATION_COUNT)
    print("Baseline observations:", TOTAL_OBSERVATIONS)
    print("Test mode:", TEST_MODE)
    print("Test records:", TEST_RECORD_COUNT)
    print("Configuration loaded successfully.")
