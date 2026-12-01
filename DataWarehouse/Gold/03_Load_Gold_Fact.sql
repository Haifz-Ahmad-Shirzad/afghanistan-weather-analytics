USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF EXISTS
    (
        SELECT 1
        FROM gold.FactWeatherObservation
    )
        THROW 50001, 'Gold fact table is not empty.', 1;

    INSERT INTO gold.FactWeatherObservation
    (
        Observation_id,
        DateKey,
        TimeKey,
        StationKey,
        LocationKey,
        WeatherConditionKey,
        Temperature,
        Humidity,
        Rainfall,
        WindSpeed,
        AtmosphericPressure
    )

    SELECT
        o.observation_id,
        dd.DateKey,
        dt.TimeKey,
        ds.StationKey,
        dl.LocationKey,

        COALESCE(dc.WeatherConditionKey, 0),

        o.temperature,
        o.humidity,
        o.rainfall,
        o.wind_speed,
        o.atmospheric_pressure

    FROM silver.WeatherObservation AS o

    INNER JOIN silver.WeatherStation AS s
        ON o.station_id = s.station_id

    INNER JOIN gold.DimDate AS dd
        ON CAST(o.observation_datetime AS DATE)
           = dd.FullDate

    INNER JOIN gold.DimTime AS dt
        ON DATEPART(HOUR, o.observation_datetime)
           = dt.HourNumber

    INNER JOIN gold.DimWeatherStation AS ds
        ON o.station_id = ds.StationID

    INNER JOIN gold.DimLocation AS dl
        ON s.district_id = dl.DistrictID

    LEFT JOIN gold.DimWeatherCondition AS dc
        ON o.condition_id = dc.Condition_id;

    IF
    (
        SELECT COUNT_BIG(*)
        FROM gold.FactWeatherObservation
    )
    <>
    (
        SELECT COUNT_BIG(*)
        FROM silver.WeatherObservation
    )
        THROW 50002, 'Silver to Gold count mismatch.', 1;

    COMMIT TRANSACTION;

    PRINT 'Gold fact loading completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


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


SELECT
    COUNT_BIG(*) AS ContentMismatches

FROM silver.WeatherObservation AS s

FULL OUTER JOIN gold.FactWeatherObservation AS f
    ON s.observation_id = f.Observation_id

WHERE
       s.observation_id IS NULL
    OR f.Observation_id IS NULL

    OR s.temperature
       IS DISTINCT FROM f.Temperature

    OR s.humidity
       IS DISTINCT FROM f.Humidity

    OR s.rainfall
       IS DISTINCT FROM f.Rainfall

    OR s.wind_speed
       IS DISTINCT FROM f.WindSpeed

    OR s.atmospheric_pressure
       IS DISTINCT FROM f.AtmosphericPressure;
GO

SELECT
    COUNT_BIG(*) AS DimensionMappingErrors

FROM gold.FactWeatherObservation AS f

INNER JOIN silver.WeatherObservation AS o
    ON f.Observation_id = o.observation_id

INNER JOIN silver.WeatherStation AS s
    ON o.station_id = s.station_id

INNER JOIN gold.DimDate AS d
    ON f.DateKey = d.DateKey

INNER JOIN gold.DimTime AS t
    ON f.TimeKey = t.TimeKey

INNER JOIN gold.DimWeatherStation AS ws
    ON f.StationKey = ws.StationKey

INNER JOIN gold.DimLocation AS l
    ON f.LocationKey = l.LocationKey

INNER JOIN gold.DimWeatherCondition AS c
    ON f.WeatherConditionKey = c.WeatherConditionKey

WHERE
       d.FullDate <> CAST(o.observation_datetime AS DATE)
    OR t.HourNumber <> DATEPART(HOUR, o.observation_datetime)
    OR ws.StationID <> o.station_id
    OR l.DistrictID <> s.district_id
    OR c.Condition_id <> COALESCE(o.condition_id, 0);
GO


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

