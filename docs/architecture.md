# Architecture

## Existing academic system
SQL Server OLTP → Bronze (raw preservation) → Silver (validation, cleansing, audit and deduplication) → Gold (star schema) → five daily marts → SQL views → Excel. Staging is a processing workspace, not a fourth medallion layer.

Gold grain: station/hour. Dimensions: DimDate, DimTime, DimWeatherStation, DimLocation, DimWeatherCondition. Measures: temperature, humidity, rainfall, wind speed and atmospheric pressure. Extreme events remain at their own grain in Silver. Aggregate event counts separately before joining daily weather summaries to avoid fan-out.

## Proposed web extension
React + TypeScript, Tailwind CSS and Apache ECharts on Vercel; FastAPI on Render; SQL Server for local warehouse access and a proposed PostgreSQL analytical serving database online. These choices are provisional and not deployed.

Browser → HTTPS REST API → read-only analytical database. No direct browser database access. Use parameterized SQL, validated filters, bounded responses, restricted CORS, environment-based secrets and read-only credentials. Never expose local SQL Server to the public internet.

Export daily summaries from viz.WeatherOverview, preserving sums and valid counts for weighted averages. Additional event severity summaries and hourly detail require separate datasets. Reconcile counts, sums, grain and event totals before publication. Label all results synthetic.
