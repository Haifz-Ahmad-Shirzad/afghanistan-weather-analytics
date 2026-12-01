# Afghanistan Weather Analytics

**Weather Pattern Mining and Extreme Weather Analysis in Afghanistan**

An academic data engineering and business intelligence project demonstrating synthetic weather generation, relational modeling, data cleansing, dimensional modeling and analytical reporting.

> **Synthetic data:** This project does not contain official historical meteorological observations. It is intended for education and engineering demonstrations, not forecasting or operational weather decisions.

## Project scope

| Attribute | Scope |
|---|---|
| Geography | 34 provinces, 401 districts |
| Weather stations | 100 synthetic stations |
| Period | 2021–2025 inclusive |
| Observation grain | One station per hour |
| Expected baseline | 4,382,400 station-hour observations |
| Measures | Temperature, humidity, rainfall, wind speed, atmospheric pressure |
| Warehouse | One fact, five dimensions, five daily data marts |

The academic implementation uses Python Faker and SQL Server. Extreme events are classified using explicit measurement thresholds, not a trained machine-learning model.

## Architecture

```mermaid
flowchart LR
 A[Python Faker] --> O[OLTP]
 O --> B[Bronze: raw]
 B --> S[Silver: clean]
 S --> G[Gold: star schema]
 G --> M[Daily data marts]
 S --> M
 M --> V[SQL visualization views]
 V --> E[Excel dashboard]
 V -. Planned export .-> P[Hosted analytics]
 P -.-> F[FastAPI]
 F -.-> R[React dashboard]
```

Bronze preserves source data; Silver validates, cleans, audits and deduplicates it; Gold provides a station-hour dimensional model. Daily marts aggregate measures and separately derived extreme-event counts. See [architecture](docs/architecture.md).

## Analytical capabilities

- Temporal, seasonal and geographical weather patterns.
- Temperature extremes, rainfall distribution, humidity, wind and pressure analysis.
- Extreme-event frequency, severity and geographical ranking.
- Twelve business-question SQL scripts plus general analytical queries.
- Daily analytical marts and visualization views for Excel reporting.

## Repository layout

| Path | Contents |
|---|---|
| [OLTP](OLTP/) | Operational schema, reference data, Python generation and validation |
| [DataWarehouse](DataWarehouse/) | Bronze, Silver, Gold and data marts |
| [Analysis](Analysis/) | General and business-requirement SQL |
| [Design](Design/) | Draw.io database models, including historical diagrams |
| [Visualization](Visualization/) | SQL views and validation; Excel workbook not included |
| [docs](docs/) | Engineering documentation |
| [frontend](frontend/) | React dashboard MVP source |
| [backend](backend/) | FastAPI MVP source |

Academic migration commit: [1178477](https://github.com/Haifz-Ahmad-Shirzad/afghanistan-weather-analytics/commit/1178477b0783f09ee36b06a44a58b81e531684a4). The migration included 72 SQL scripts, 13 Python scripts, six diagrams and four reference datasets.

## Getting started safely

Prerequisites for the original implementation: SQL Server 2022, a compatible SQL client, Python 3.12, Microsoft ODBC Driver 17 for SQL Server and Windows integrated authentication.

```powershell
git clone https://github.com/Haifz-Ahmad-Shirzad/afghanistan-weather-analytics.git
cd afghanistan-weather-analytics
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

These commands prepare the Python environment only. They do not create or populate a database. Dependency installation on a fresh environment has not yet been independently tested.

**Do not execute all SQL files in filename order.** Some are historical migrations, recovery scripts or destructive load operations. The current source snapshot has unresolved staging dependencies and machine-specific configuration. Use an isolated instance for future rebuild tests; never target the completed academic databases.

## Project status

| Component | Status |
|---|---|
| Academic SQL/Python source | Migrated |
| Populated academic warehouse | Previously validated locally; not independently rerun here |
| Excel dashboard | Previously implemented locally; workbook excluded |
| Fresh database reconstruction | Not verified |
| Automated CI | Planned |
| Web dashboard and API | MVP source implemented; runtime untested |
| Cloud deployment | Not deployed |

## Documentation

- [Web development and startup](docs/web-development.md)
- [Execution order and safety gates](docs/execution-order.md)
- [Documentation index](docs/README.md)
- [Architecture](docs/architecture.md)
- [Data sources and attribution](docs/data-sources.md)
- [Migration procedure](docs/migration.md)
- [Known issues](docs/known-issues.md)
- [Roadmap](docs/roadmap.md)

Generated bulk data, credentials, database backups and local reports are intentionally excluded. Geographic reference data has separate attribution; no blanket software license is asserted pending the owner's decision.
