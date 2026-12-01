USE AfghanistanWeatherDW;
GO

SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS ViewName

FROM sys.views

WHERE SCHEMA_NAME(schema_id) = 'viz'

ORDER BY name;
GO



SELECT
    'WeatherOverview' AS ViewName,
    COUNT_BIG(*) AS TotalRecords
FROM viz.WeatherOverview

UNION ALL

SELECT 'TemperatureAnalysis', COUNT_BIG(*)
FROM viz.TemperatureAnalysis

UNION ALL

SELECT 'HumidityAnalysis', COUNT_BIG(*)
FROM viz.HumidityAnalysis

UNION ALL

SELECT 'RainfallAnalysis', COUNT_BIG(*)
FROM viz.RainfallAnalysis

UNION ALL

SELECT 'WindSpeedAnalysis', COUNT_BIG(*)
FROM viz.WindSpeedAnalysis

UNION ALL

SELECT 'PressureAnalysis', COUNT_BIG(*)
FROM viz.PressureAnalysis;
GO



SELECT
    COUNT_BIG(*) AS TotalStationDays,

    COUNT(DISTINCT StationKey) AS TotalStations,

    COUNT(DISTINCT Province) AS TotalProvinces,

    COUNT(DISTINCT FullDate) AS TotalDays,

    COUNT(DISTINCT [Year]) AS TotalYears,

    SUM(ObservationCount) AS TotalObservations,

    SUM(TotalExtremeEvents) AS TotalExtremeEvents

FROM viz.WeatherOverview;
GO


