# Data Sources and Attribution

## Geographical reference data

Provider: Open Admin Data

Dataset: Afghanistan Administrative Divisions

Source:
https://github.com/open-admin-data/afghanistan-administrative-divisions

Website:
https://openadmindata.org/af/

License: Creative Commons Attribution 4.0 International (CC BY 4.0)

License URL:
https://creativecommons.org/licenses/by/4.0/

### Files

- OLTP/data/all-district.json
- OLTP/data/all-flat.csv
- OLTP/data/afghanistan_districts.csv

The processed district dataset was created by extracting,
normalizing and mapping geographical records using
OLTP/import_districts.py.

The project uses 34 provinces and 401 districts.

## Synthetic weather data

Weather station references, weather observations and extreme
weather events are synthetic academic data.

The station reference dataset contains 100 synthetic stations.

These records do not represent verified operational weather
stations or actual historical meteorological observations.

Generated weather datasets are excluded from version control
and can be generated using the supplied Python scripts,
subject to the documented database prerequisites.
