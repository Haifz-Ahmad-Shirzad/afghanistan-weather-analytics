# Afghanistan Weather Analytics

Weather Pattern Mining and Extreme Weather Analysis in Afghanistan — a university data warehouse and analytics project.

## Academic implementation

Synthetic hourly weather data, 2021–2025: 100 stations, 34 provinces, 401 districts. The original implementation includes seven OLTP entities, Python Faker, SQL Server Medallion Architecture, one fact table, five dimensions, five daily data marts, twelve business questions and an Excel dashboard.

```mermaid
flowchart LR
 A[OLTP] --> B[Bronze] --> S[Silver] --> G[Gold] --> M[Data marts] --> V[Excel]
 M -. Planned export .-> P[Hosted analytical data] -.-> F[FastAPI] -.-> R[React dashboard]
```

## Repository layout

| Directory | Purpose |
|---|---|
| OLTP | Original operational database and generation scripts |
| DataWarehouse | Bronze, Silver, Gold and marts |
| Analysis | Analytical SQL |
| Design | ERD and dimensional models |
| Visualization | Excel reports |
| docs | Architecture and migration guidance |
| frontend | Planned React/TypeScript dashboard |
| backend | Planned FastAPI service |

## Status

Repository initialization. Original academic files are pending migration. The populated academic database was previously validated; complete fresh-install script reproducibility remains unverified. The web application and public demo are planned, not deployed.

## Limitations

Synthetic data, not official historical measurements. Descriptive and rule-based analysis, not trained machine learning. Not suitable for operational weather decisions.

See [architecture](docs/architecture.md) and [migration guide](docs/migration.md). Never commit credentials, bulk datasets or database backups.
