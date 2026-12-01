USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;

-- 10.1: Fact loading reconciliation

SELECT
    (SELECT COUNT_BIG(*)
     FROM silver.WeatherObservation) AS SilverRecords,

    (SELECT COUNT_BIG(*)
     FROM gold.FactWeatherObservation) AS GoldRecords,

    (SELECT COUNT_BIG(*)
     FROM silver.WeatherObservation)
    -
    (SELECT COUNT_BIG(*)
     FROM gold.FactWeatherObservation) AS Difference;
GO


-- 10.2: Fact completeness

SELECT
    COUNT_BIG(*) AS TotalFactRecords,
    COUNT(DISTINCT StationKey) AS TotalStations,
    COUNT(DISTINCT DateKey) AS TotalDates,
    COUNT(DISTINCT TimeKey) AS TotalHours,

    COUNT_BIG(CASE
        WHEN WeatherConditionKey = 0
        THEN 1 END) AS UnknownConditions

FROM gold.FactWeatherObservation;
GO


-- 10.3: Measurement content validation

SELECT
    COUNT_BIG(*) AS ContentMismatches

FROM silver.WeatherObservation AS s

FULL OUTER JOIN gold.FactWeatherObservation AS f
    ON s.observation_id = f.Observation_id

WHERE
       s.observation_id IS NULL
    OR f.Observation_id IS NULL
    OR s.temperature IS DISTINCT FROM f.Temperature
    OR s.humidity IS DISTINCT FROM f.Humidity
    OR s.rainfall IS DISTINCT FROM f.Rainfall
    OR s.wind_speed IS DISTINCT FROM f.WindSpeed
    OR s.atmospheric_pressure
       IS DISTINCT FROM f.AtmosphericPressure;
GO


-- 10.4: Dimension mapping validation

SELECT
    COUNT_BIG(*) AS DimensionMappingErrors

FROM gold.FactWeatherObservation AS f

LEFT JOIN silver.WeatherObservation AS o
    ON f.Observation_id = o.observation_id

LEFT JOIN silver.WeatherStation AS s
    ON o.station_id = s.station_id

LEFT JOIN gold.DimDate AS d
    ON f.DateKey = d.DateKey

LEFT JOIN gold.DimTime AS t
    ON f.TimeKey = t.TimeKey

LEFT JOIN gold.DimWeatherStation AS ws
    ON f.StationKey = ws.StationKey

LEFT JOIN gold.DimLocation AS l
    ON f.LocationKey = l.LocationKey

LEFT JOIN gold.DimWeatherCondition AS c
    ON f.WeatherConditionKey = c.WeatherConditionKey

WHERE
       o.observation_id IS NULL
    OR s.station_id IS NULL
    OR d.DateKey IS NULL
    OR t.TimeKey IS NULL
    OR ws.StationKey IS NULL
    OR l.LocationKey IS NULL
    OR c.WeatherConditionKey IS NULL

    OR d.FullDate <> CAST(o.observation_datetime AS DATE)
    OR t.HourNumber <> DATEPART(HOUR, o.observation_datetime)
    OR ws.StationID <> o.station_id
    OR l.DistrictID <> s.district_id
    OR c.Condition_id <> COALESCE(o.condition_id, 0);
GO


-- 10.5: Granularity validation

SELECT
    COUNT_BIG(*) AS DuplicateGrainGroups

FROM
(
    SELECT
        StationKey,
        DateKey,
        TimeKey

    FROM gold.FactWeatherObservation

    GROUP BY
        StationKey,
        DateKey,
        TimeKey

    HAVING COUNT_BIG(*) > 1

) AS DuplicateGroups;
GO


-- Additional: NULL measurement preservation

SELECT
    COUNT_BIG(CASE WHEN Temperature IS NULL
        THEN 1 END) AS MissingTemperature,

    COUNT_BIG(CASE WHEN Humidity IS NULL
        THEN 1 END) AS MissingHumidity,

    COUNT_BIG(CASE WHEN Rainfall IS NULL
        THEN 1 END) AS MissingRainfall,

    COUNT_BIG(CASE WHEN WindSpeed IS NULL
        THEN 1 END) AS MissingWindSpeed,

    COUNT_BIG(CASE WHEN AtmosphericPressure IS NULL
        THEN 1 END) AS MissingPressure

FROM gold.FactWeatherObservation;
GO


