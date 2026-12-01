# Database execution order

Baseline: academic commit `1178477`. This is a dependency-oriented reconstruction manifest, NOT an executable runbook or a verified clean installation. All 85 SQL/Python paths are inventoried below; critical dependencies were inspected directly, while remaining entries are provisional classifications based on filenames. No database was executed.

## Safety gates

Use a disposable SQL Server instance containing neither academic database. Scripts use fixed database names AfghanistanWeatherOLTP and AfghanistanWeatherDW. Review server, permissions, storage and backup paths before execution. Do not run the entire directory recursively. Stop at any failed validation. Historical migrations are excluded from the fresh-build path.

## A. OLTP setup (paths relative to OLTP/SQL)

| Order | File | Purpose |
|---|---|---|
| A1 | Setup/01_Create_Database.sql | Create OLTP database |
| A2 | Setup/02_Create_Tables_V2.sql | Seven tables |
| A3 | Setup/03_Relax_Constraints_V2.sql | Nullable dirty-data fields |
| A4 | Setup/04_Create_Indexes_V2.sql | Six indexes |
| A5 | Setup/05_Optimize_Database_Storage.sql | Review storage settings before applying |
| A6 | Validation/01_Verify_Physical_Database.sql | Physical schema check |
| A7 | ReferenceData/01_Insert_Provinces.sql | Province seed |
| A8 | ../import_districts.py | Import districts from all-district.json and all-flat.csv; writes normalized CSV and database |
| A9 | ReferenceData/03_Insert_WeatherConditions.sql | Condition seed |
| A10 | ReferenceData/04_Insert_ExtremeEventTypes.sql | Event type seed |

Gate: 34 provinces, 401 districts, 8 conditions, 4 event types. Review district identity mapping before using station reference CSV.

## B. Generation and loading (paths relative to OLTP/DataGenerationV2)

**BLOCKED:** Both raw station and observation generators query 100 existing clean stations from dbo.WeatherStation; the active raw loader requires that table to be empty. A clean-station seed/import and a safe transition to an empty raw target are missing from the verified workflow. Do not truncate a live database to resolve this. Design separate generation and loading targets or an explicitly reviewed isolated seed/reset workflow.

| Order | File | Dependency / purpose |
|---|---|---|
| B0 | ../test_connection.py | Optional connectivity check; verify its server configuration |
| B1 | config.py | Shared settings; seed 42, full mode, fixed hostname |
| B2 | validate_reference_mapping.py | Check station reference CSV against district IDs/names |
| B3 | export_station_reference.py | Optional export from existing clean station table; overwrites reference CSV |
| B4 | generate_raw_weather_stations.py | Reads 100 clean stations, writes weather_stations_raw.csv |
| B5 | generate_raw_weather_observations.py | Reads clean stations, geography and conditions; writes observation CSV, generation audit and event_candidates.csv |
| B6 | generate_raw_extreme_events.py | Consumes event_candidates.csv; writes event CSV and event audit |
| B7 | validate_generated_dataset.py | Validate raw CSVs and database references; review resource usage |
| B8 | validate_full_dataset.py | Full CSV and audit validation |
| B9 | ../SQL/02_Pre_Load_Validation.sql | Check target counts before loading |
| B10 | load_raw_dataset.py | Active transactional raw loader; requires empty station/observation/event tables and full-mode counts |
| B11 | validate_loaded_dataset.py | Reconcile loaded records with CSVs |

Historical only: load_raw_dataset_migration_backup.py truncates existing business tables; never use as the default loader.

Full-mode loader expects 100 stations, 4,386,782 observations and 925,189 events; total seven-table rows 5,312,518. These are baseline-specific assertions, not universal weather statistics. Test mode is not an established end-to-end rebuild path.

## C. OLTP verification (relative to OLTP/SQL)

- Validation/03_Check_Database_Storage.sql
- Validation/04_Post_Load_Validation.sql
- Validation/05_Validate_Raw_Data_Quality.sql
- Validation/06_Check_Database_Integrity.sql
- Analysis/01_OLTP_Analytical_Queries.sql
- Backup/01_Backup_OLTP_V2.sql (optional; review destination)
- Backup/02_Verify_OLTP_V2_Backup.sql (after backup; review filename)

## D. Warehouse initialization and Bronze (relative to DataWarehouse)

1. 01_Create_DW_Database.sql — creates bronze, silver, gold; staging schema is missing.
2. 02_Configure_DW_Storage.sql — review storage settings.
3. Bronze/02_Create_Bronze_Tables_V2.sql — fresh raw tables.
4. Bronze/03_Validate_Bronze_Structure_V2.sql.
5. Bronze/04_Load_Bronze_V2.sql — requires empty Bronze tables and populated OLTP.
6. Bronze/05_Validate_Bronze_Counts_V2.sql.
7. Bronze/06_Validate_Bronze_Content_V2.sql.
8. Bronze/07_Backup_Bronze_V2.sql — optional reviewed backup.
9. Bronze/08_Verify_Bronze_V2_Backup.sql — verify selected backup.

Historical only: Bronze/01_Inspect_Bronze_V1.sql and Bronze/02_Modify_Bronze_Structure_V2.sql. The latter truncates all seven Bronze tables. Do not run after fresh V2 creation.

Gate: Bronze matches OLTP counts and raw content.

## E. Silver (relative to DataWarehouse/Silver)

| Order | File | Purpose / status |
|---|---|---|
| E1 | 01_Profile_Bronze_Data.sql | Profile raw data |
| E2 | 02_Create_Silver_Tables.sql | Clean tables |
| E3 | 03_Create_Audit_Tables.sql | Audit infrastructure |
| E4 | 04_Load_Reference_Data.sql | Clean reference data |
| E5 | 05_Transform_WeatherStations.sql | Clean stations |
| E6 | 06_Transform_WeatherObservations.sql | BLOCKED: requires existing empty #ObservationStage in same SQL session |
| E7 | 07_Recovery_ObservationAudit.sql | Recovery only: partial measurement audit; not a complete audit pipeline |
| E8 | 08_Quarantine_Deduplicate_Observations.sql | Requires persistent staging observations and existing duplicate map |
| E9 | 09_Load_Validate_WeatherObservations.sql | Requires persistent observations, audit, rejected rows and duplicate map |
| E10 | 10_Transform_ExtremeWeatherEvents.sql | Requires staging schema and cleaned observations |
| E11 | 11_Load_Validate_ExtremeWeatherEvents.sql | Load/validate events |
| E12 | 12_Finalize_Silver.sql | Final checks |

**STOP before E6.** Recover the temporary staging definition, persistent staging schema/table creation, transfer from #ObservationStage, complete audit transfer from #ObservationAuditStage, and duplicate-map population. Inspect hardcoded baseline assertions and transaction boundaries. Do not treat recovery scripts as a replacement for missing operations. E7 is not a default fresh-build step.

## F. Gold and marts (relative to DataWarehouse)

Only after Silver is validated:

1. Gold/01_Create_Gold_Tables.sql
2. Gold/02_Load_Gold_Dimensions.sql
3. Gold/03_Load_Gold_Fact.sql (empty fact required; count must match Silver)
4. Gold/04_Validate_Gold_Fact.sql
5. Gold/05_Finalize_Gold.sql (review backup/path operations)
6. DataMarts/01_Create_Mart_Schema.sql
7. DataMarts/02_Create_Data_Marts.sql
8. DataMarts/03_Load_Data_Marts.sql (empty marts required)
9. DataMarts/04_Validate_Data_Marts.sql

Gate: unique station-hour fact grain, dimension references valid, daily station-grain marts reconciled against Gold measures and Silver event counts.

## G. Analytics (relative to Analysis)

General queries, after Gold/marts and their dependencies are available:

- 01_Overall_Analysis.sql
- 02_Temperature_Analysis.sql
- 03_Humidity_Analysis.sql
- 04_Rainfall_Analysis.sql
- 05_WindSpeed_Analysis.sql
- 06_Pressure_Analysis.sql
- 07_ExtremeEvent_Analysis.sql
- 08_Ranking_Analysis.sql

BusinessRequirements/:

- Q01_Temperature_Analysis.sql
- Q02_Station_Temperature_Extremes.sql
- Q03_Rainfall_Distribution.sql
- Q04_Humidity_Analysis.sql
- Q05_WindSpeed_Analysis.sql
- Q06_Pressure_Analysis.sql
- Q07_ExtremeEvent_Temporal_Analysis.sql
- Q08_ExtremeEvent_Type_Analysis.sql
- Q09_ExtremeEvent_Geographical_Analysis.sql
- Q10_Weather_Ranking.sql
- Q11_WeatherCondition_Analysis.sql
- Q12_ExtremeEvent_Severity_Analysis.sql

Individual query dependencies and expected result sets still require detailed review.

## H. Visualization and final backup

1. Visualization/01_Create_Visualization_Views.sql — creates viz schema and reporting views over marts and dimensions.
2. Visualization/02_Validate_Visualization_Views.sql — reconcile reporting outputs.
3. DataWarehouse/06_Final_DW_Backup.sql — optional final backup after validation; review integrity checks, directory and restore verification.
4. Connect a separate Excel workbook to validated views (original workbook excluded).

## Completion criteria

All gates pass on an isolated instance, no missing objects, full reconciliation and a documented test restore. Record actual outputs separately. This manifest does not certify reproducibility.
