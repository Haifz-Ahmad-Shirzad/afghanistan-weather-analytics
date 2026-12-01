import os

import pyodbc

# Replace with your actual SSMS server name
SERVER = os.getenv("WEATHER_SQL_SERVER", "localhost")
DATABASE = os.getenv("WEATHER_SQL_DATABASE", "AfghanistanWeatherOLTP")

print("Available ODBC drivers:")
print(pyodbc.drivers())

connection = pyodbc.connect(
    f"DRIVER={{{os.getenv('WEATHER_SQL_DRIVER', 'ODBC Driver 17 for SQL Server')}}};"
    f"SERVER={SERVER};"
    f"DATABASE={DATABASE};"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;",
    timeout=10
)

cursor = connection.cursor()

cursor.execute("SELECT DB_NAME()")
print("Connected Database:", cursor.fetchone()[0])

cursor.execute("SELECT COUNT(*) FROM dbo.Province")
print("Total Provinces:", cursor.fetchone()[0])

cursor.execute("SELECT COUNT(*) FROM dbo.District")
print("Total Districts:", cursor.fetchone()[0])

connection.close()

print("SQL Server connection successful!")
