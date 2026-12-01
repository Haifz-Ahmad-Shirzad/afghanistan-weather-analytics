# Known issues

Baseline: academic migration commit `1178477`.

| Issue | Status / mitigation |
|---|---|
| Staging schema absent from warehouse initialization | Confirmed in DataWarehouse/01_Create_DW_Database.sql; investigate staging table creation and population before a fresh rebuild. |
| Machine-specific SQL Server configuration | Baseline hardcoded hostname replaced with environment-based settings in three Python entry points; SQL database names remain fixed. |
| Clean station seed and raw-load transition | Generators require 100 existing clean stations; active loader requires zero stations. Resolve in an isolated workflow. See [execution order](execution-order.md). |
| Fresh-install reproducibility | Not verified; test only on an isolated SQL Server instance with no academic databases. |
| SQL whitespace warnings | Retained intentionally in the migration snapshot. |
| Diagram and local-path privacy review | Final confirmation outstanding; review published history and remediate any sensitive material if discovered. |
| Reference data provenance | Attribution documented; exact upstream revision not established. |
| Excel dashboard and academic reports | Not included in the repository. |
| Web application | MVP source implemented; dependencies, runtime and deployment untested. |

Never run historical migration, truncate, load or backup scripts against the completed academic database without explicit review. Synthetic results are not official weather measurements.
