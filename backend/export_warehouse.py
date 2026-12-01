"""Run from backend after installing root requirements (pyodbc). SELECT only."""
import argparse
import csv
import os
from pathlib import Path
from app.analytics import COLUMNS, read_rows, aggregate

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("--server", default=os.getenv("WEATHER_SQL_SERVER","localhost"))
    args = parser.parse_args()
    import pyodbc
    driver = os.getenv("WEATHER_SQL_DRIVER","ODBC Driver 17 for SQL Server")
    if any(c in args.server+driver for c in ";{}"):
        parser.error("Invalid connection setting")
    output = args.output
    if output.exists():
        parser.error("Output already exists")
    tmp = output.with_suffix(output.suffix+".partial")
    if tmp.exists():
        parser.error("Partial output already exists")
    conn = pyodbc.connect(f"DRIVER={{{driver}}};SERVER={args.server};DATABASE=AfghanistanWeatherDW;Trusted_Connection=yes;", timeout=10)
    try:
        cursor = conn.cursor()
        cursor.execute("SELECT "+",".join("["+c+"]" for c in COLUMNS)+" FROM viz.WeatherOverview ORDER BY StationKey, FullDate")
        with tmp.open("x", encoding="utf-8", newline="") as f:
            writer = csv.writer(f)
            writer.writerow(COLUMNS)
            while batch := cursor.fetchmany(5000):
                writer.writerows(batch)
        rows = read_rows(tmp)
        summary = aggregate(rows)
        print("Station-days:",len(rows),"Summary:",summary)
        if len(rows)!=182600 or summary["observations"]!=4379105 or summary["events"]!=919029:
            raise ValueError("Export differs from academic baseline; inspect before publishing")
        tmp.rename(output)
    finally:
        conn.close()

if __name__ == "__main__":
    main()
