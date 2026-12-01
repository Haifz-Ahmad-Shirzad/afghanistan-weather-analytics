USE AfghanistanWeatherDW;
GO

SELECT 'Province' AS TableName,
    COUNT_BIG(*) AS RecordCount
FROM bronze.Province

UNION ALL

SELECT 'District', COUNT_BIG(*)
FROM bronze.District

UNION ALL

SELECT 'WeatherStation', COUNT_BIG(*)
FROM bronze.WeatherStation

UNION ALL

SELECT 'WeatherCondition', COUNT_BIG(*)
FROM bronze.WeatherCondition

UNION ALL

SELECT 'ExtremeEventType', COUNT_BIG(*)
FROM bronze.ExtremeEventType

UNION ALL

SELECT 'WeatherObservation', COUNT_BIG(*)
FROM bronze.WeatherObservation

UNION ALL

SELECT 'ExtremeWeatherEvent', COUNT_BIG(*)
FROM bronze.ExtremeWeatherEvent;
GO



USE AfghanistanWeatherDW;
GO

SELECT
    COUNT_BIG(*) AS TotalObservations,

    COUNT_BIG(*) - COUNT_BIG(temperature)
        AS MissingTemperature,

    COUNT_BIG(*) - COUNT_BIG(humidity)
        AS MissingHumidity,

    COUNT_BIG(*) - COUNT_BIG(rainfall)
        AS MissingRainfall,

    COUNT_BIG(*) - COUNT_BIG(wind_speed)
        AS MissingWindSpeed,

    COUNT_BIG(*) - COUNT_BIG(atmospheric_pressure)
        AS MissingPressure,

    COUNT_BIG(
        CASE
            WHEN temperature IS NULL
              OR humidity IS NULL
              OR rainfall IS NULL
              OR wind_speed IS NULL
              OR atmospheric_pressure IS NULL
            THEN 1
        END
    ) AS RecordsWithMissingMeasurements

FROM bronze.WeatherObservation;
GO



SELECT
    COUNT_BIG(CASE
        WHEN temperature IS NOT NULL
        AND TRY_CAST(temperature AS DECIMAL(10,2)) IS NULL
        THEN 1 END) AS InvalidTemperature,

    COUNT_BIG(CASE
        WHEN humidity IS NOT NULL
        AND TRY_CAST(humidity AS DECIMAL(10,2)) IS NULL
        THEN 1 END) AS InvalidHumidity,

    COUNT_BIG(CASE
        WHEN rainfall IS NOT NULL
        AND TRY_CAST(rainfall AS DECIMAL(10,2)) IS NULL
        THEN 1 END) AS InvalidRainfall,

    COUNT_BIG(CASE
        WHEN wind_speed IS NOT NULL
        AND TRY_CAST(wind_speed AS DECIMAL(10,2)) IS NULL
        THEN 1 END) AS InvalidWindSpeed,

    COUNT_BIG(CASE
        WHEN atmospheric_pressure IS NOT NULL
        AND TRY_CAST(atmospheric_pressure AS DECIMAL(10,2)) IS NULL
        THEN 1 END) AS InvalidPressure

FROM bronze.WeatherObservation;
GO



SELECT
    temperature_unit AS TemperatureUnit,
    COUNT_BIG(*) AS RecordCount
FROM bronze.WeatherObservation
GROUP BY temperature_unit
ORDER BY RecordCount DESC;
GO


-- Query 5: Date format and timestamp profiling

SELECT
    COUNT_BIG(*) AS TotalObservations,

    COUNT_BIG(CASE
        WHEN TRY_CONVERT(
            DATETIME2(0), observation_datetime, 120
        ) IS NOT NULL
        THEN 1 END) AS StandardDateFormat,

    COUNT_BIG(CASE
        WHEN TRY_CONVERT(
            DATETIME2(0), observation_datetime, 120
        ) IS NULL
        AND TRY_CONVERT(
            DATETIME2(0), observation_datetime, 103
        ) IS NOT NULL
        THEN 1 END) AS AlternativeDateFormat,

    COUNT_BIG(CASE
        WHEN observation_datetime IS NOT NULL
        AND TRY_CONVERT(
            DATETIME2(0), observation_datetime, 120
        ) IS NULL
        AND TRY_CONVERT(
            DATETIME2(0), observation_datetime, 103
        ) IS NULL
        THEN 1 END) AS InvalidTimestamp,

    COUNT_BIG(*) - COUNT_BIG(observation_datetime)
        AS MissingTimestamp

FROM bronze.WeatherObservation;
GO


-- Query 5: Date format and timestamp profiling

SELECT
    COUNT_BIG(*) AS TotalObservations,

    COUNT_BIG(CASE
        WHEN TRY_CONVERT(
            DATETIME2(0), observation_datetime, 120
        ) IS NOT NULL
        THEN 1 END) AS StandardDateFormat,

    COUNT_BIG(CASE
        WHEN TRY_CONVERT(
            DATETIME2(0), observation_datetime, 120
        ) IS NULL
        AND TRY_CONVERT(
            DATETIME2(0), observation_datetime, 103
        ) IS NOT NULL
        THEN 1 END) AS AlternativeDateFormat,

    COUNT_BIG(CASE
        WHEN observation_datetime IS NOT NULL
        AND TRY_CONVERT(
            DATETIME2(0), observation_datetime, 120
        ) IS NULL
        AND TRY_CONVERT(
            DATETIME2(0), observation_datetime, 103
        ) IS NULL
        THEN 1 END) AS InvalidTimestamp,

    COUNT_BIG(*) - COUNT_BIG(observation_datetime)
        AS MissingTimestamp

FROM bronze.WeatherObservation;
GO


-- Query 6: Invalid measurement ranges

SELECT
    COUNT_BIG(*) AS TotalObservations,

    COUNT_BIG(CASE
        WHEN TRY_CAST(humidity AS DECIMAL(10,2))
             NOT BETWEEN 0 AND 100
        THEN 1 END) AS InvalidHumidity,

    COUNT_BIG(CASE
        WHEN TRY_CAST(rainfall AS DECIMAL(10,2)) < 0
        THEN 1 END) AS NegativeRainfall,

    COUNT_BIG(CASE
        WHEN TRY_CAST(wind_speed AS DECIMAL(10,2)) < 0
        THEN 1 END) AS NegativeWindSpeed,

    COUNT_BIG(CASE
        WHEN TRY_CAST(atmospheric_pressure AS DECIMAL(10,2)) <= 0
        THEN 1 END) AS InvalidPressure

FROM bronze.WeatherObservation;
GO

-- Query 7: Duplicate observation grains

WITH ParsedObservations AS
(
    SELECT
        o.observation_id,
        o.station_id,

        COALESCE(
            TRY_CONVERT(DATETIME2(0),
                o.observation_datetime, 120),
            TRY_CONVERT(DATETIME2(0),
                o.observation_datetime, 103)
        ) AS ObservationDateTime

    FROM bronze.WeatherObservation AS o

    INNER JOIN bronze.WeatherStation AS s
        ON o.station_id = s.station_id
),

DuplicateGroups AS
(
    SELECT
        station_id,
        ObservationDateTime,
        COUNT_BIG(*) AS RecordCount

    FROM ParsedObservations

    WHERE ObservationDateTime IS NOT NULL

    GROUP BY
        station_id,
        ObservationDateTime

    HAVING COUNT_BIG(*) > 1
)

SELECT
    COUNT_BIG(*) AS DuplicateGroups,
    SUM(RecordCount) AS RecordsInDuplicateGroups,
    SUM(RecordCount - 1) AS ExcessDuplicateRecords

FROM DuplicateGroups;
GO


-- Query 8: Invalid reference profiling

SELECT
    'WeatherObservation -> WeatherStation'
        AS Relationship,
    COUNT_BIG(*) AS InvalidReferences

FROM bronze.WeatherObservation AS o
LEFT JOIN bronze.WeatherStation AS s
    ON o.station_id = s.station_id
WHERE s.station_id IS NULL

UNION ALL

SELECT
    'WeatherObservation -> WeatherCondition',
    COUNT_BIG(*)

FROM bronze.WeatherObservation AS o
LEFT JOIN bronze.WeatherCondition AS c
    ON o.condition_id = c.condition_id
WHERE c.condition_id IS NULL

UNION ALL

SELECT
    'ExtremeWeatherEvent -> WeatherObservation',
    COUNT_BIG(*)

FROM bronze.ExtremeWeatherEvent AS e
LEFT JOIN bronze.WeatherObservation AS o
    ON e.observation_id = o.observation_id
WHERE o.observation_id IS NULL

UNION ALL

SELECT
    'ExtremeWeatherEvent -> ExtremeEventType',
    COUNT_BIG(*)

FROM bronze.ExtremeWeatherEvent AS e
LEFT JOIN bronze.ExtremeEventType AS t
    ON e.event_type_id = t.event_type_id
WHERE t.event_type_id IS NULL;
GO


-- Query 9: Weather station data quality

SELECT
    COUNT_BIG(*) AS TotalStations,

    COUNT_BIG(CASE
        WHEN latitude IS NULL
        THEN 1 END) AS MissingLatitude,

    COUNT_BIG(CASE
        WHEN TRY_CAST(latitude AS DECIMAL(9,6))
             NOT BETWEEN -90 AND 90
        THEN 1 END) AS InvalidLatitude,

    COUNT_BIG(CASE
        WHEN TRY_CAST(longitude AS DECIMAL(9,6))
             NOT BETWEEN -180 AND 180
        THEN 1 END) AS InvalidLongitude,

    COUNT_BIG(CASE
        WHEN elevation IS NOT NULL
        AND TRY_CAST(elevation AS DECIMAL(10,2)) IS NULL
        THEN 1 END) AS NonNumericElevation,

    COUNT_BIG(CASE
        WHEN DATALENGTH(station_name)
             <> DATALENGTH(TRIM(station_name))
        THEN 1 END) AS ExtraSpaces,

    COUNT_BIG(CASE
        WHEN station_name COLLATE Latin1_General_100_BIN2
             = UPPER(station_name) COLLATE Latin1_General_100_BIN2
        THEN 1 END) AS UppercaseNames

FROM bronze.WeatherStation;
GO


-- Query 10.1: Severity distribution

SELECT
    severity_level COLLATE Latin1_General_100_BIN2
        AS SeverityLevel,

    DATALENGTH(severity_level) AS ByteLength,

    COUNT_BIG(*) AS RecordCount

FROM bronze.ExtremeWeatherEvent

GROUP BY
    severity_level COLLATE Latin1_General_100_BIN2,
    DATALENGTH(severity_level)

ORDER BY RecordCount DESC;
GO

-- Query 10.2: Severity quality violations

SELECT
    COUNT_BIG(*) AS TotalEvents,

    COUNT_BIG(CASE
        WHEN severity_level IS NULL
        THEN 1 END) AS MissingSeverity,

    COUNT_BIG(CASE
        WHEN DATALENGTH(severity_level)
             <> DATALENGTH(TRIM(severity_level))
        THEN 1 END) AS ExtraSpaces,

    COUNT_BIG(CASE
        WHEN severity_level COLLATE Latin1_General_100_BIN2
             IN ('MODERATE', 'HIGH', 'CRITICAL')
        THEN 1 END) AS UppercaseSeverity,

    COUNT_BIG(CASE
        WHEN UPPER(TRIM(severity_level)) IN
             ('MEDIUM', 'SEVERE', 'EXTREME')
        THEN 1 END) AS AlternativeSeverity,

    COUNT_BIG(CASE
        WHEN severity_level IS NOT NULL
        AND UPPER(TRIM(severity_level)) NOT IN
        (
            'LOW', 'MODERATE', 'HIGH', 'CRITICAL',
            'MEDIUM', 'SEVERE', 'EXTREME'
        )
        THEN 1 END) AS InvalidSeverity

FROM bronze.ExtremeWeatherEvent;
GO


-- Query 10.3: Duplicate extreme weather events

WITH DuplicateEvents AS
(
    SELECT
        e.observation_id,
        e.event_type_id,
        COUNT_BIG(*) AS RecordCount

    FROM bronze.ExtremeWeatherEvent AS e

    INNER JOIN bronze.WeatherObservation AS o
        ON e.observation_id = o.observation_id

    INNER JOIN bronze.ExtremeEventType AS t
        ON e.event_type_id = t.event_type_id

    GROUP BY
        e.observation_id,
        e.event_type_id

    HAVING COUNT_BIG(*) > 1
)

SELECT
    COUNT_BIG(*) AS DuplicateGroups,
    SUM(RecordCount) AS RecordsInDuplicateGroups,
    SUM(RecordCount - 1) AS ExcessDuplicateRecords

FROM DuplicateEvents;
GO

-- Query 10.4: Event description consistency

SELECT
    COUNT_BIG(*) AS EventsWithValidType,

    COUNT_BIG(CASE
        WHEN e.description =
             CONCAT(t.event_type_name, ' recorded')
        THEN 1 END) AS MatchingDescriptions,

    COUNT_BIG(CASE
        WHEN e.description <>
             CONCAT(t.event_type_name, ' recorded')
        THEN 1 END) AS DescriptionMismatches,

    COUNT_BIG(CASE
        WHEN e.description IS NULL
        THEN 1 END) AS MissingDescriptions

FROM bronze.ExtremeWeatherEvent AS e

INNER JOIN bronze.ExtremeEventType AS t
    ON e.event_type_id = t.event_type_id;
GO

-- Query 10.5: Event threshold consistency

WITH ParsedMeasurements AS
(
    SELECT
        observation_id,

        CASE
            WHEN temperature_unit = 'F'
            THEN
                (TRY_CAST(temperature AS DECIMAL(10,2)) - 32)
                * 5.0 / 9.0

            WHEN temperature_unit = 'C'
            THEN TRY_CAST(temperature AS DECIMAL(10,2))

            ELSE NULL
        END AS TemperatureCelsius,

        TRY_CAST(rainfall AS DECIMAL(10,2))
            AS Rainfall,

        TRY_CAST(wind_speed AS DECIMAL(10,2))
            AS WindSpeed

    FROM bronze.WeatherObservation
),

EventValidation AS
(
    SELECT
        e.event_id,
        t.event_type_name,

        CASE
            WHEN t.event_type_name = 'Extreme Heat'
            THEN
                CASE
                    WHEN p.TemperatureCelsius IS NULL
                    THEN 'Unverifiable'
                    WHEN p.TemperatureCelsius >= 45
                    THEN 'Valid'
                    ELSE 'Mismatch'
                END

            WHEN t.event_type_name = 'Extreme Cold'
            THEN
                CASE
                    WHEN p.TemperatureCelsius IS NULL
                    THEN 'Unverifiable'
                    WHEN p.TemperatureCelsius <= -25
                    THEN 'Valid'
                    ELSE 'Mismatch'
                END

            WHEN t.event_type_name = 'Heavy Rainfall'
            THEN
                CASE
                    WHEN p.Rainfall IS NULL
                    THEN 'Unverifiable'
                    WHEN p.Rainfall >= 15
                    THEN 'Valid'
                    ELSE 'Mismatch'
                END

            WHEN t.event_type_name = 'Strong Wind'
            THEN
                CASE
                    WHEN p.WindSpeed IS NULL
                    THEN 'Unverifiable'
                    WHEN p.WindSpeed >= 50
                    THEN 'Valid'
                    ELSE 'Mismatch'
                END

            ELSE 'Unverifiable'

        END AS ValidationStatus

    FROM bronze.ExtremeWeatherEvent AS e

    INNER JOIN ParsedMeasurements AS p
        ON e.observation_id = p.observation_id

    INNER JOIN bronze.ExtremeEventType AS t
        ON e.event_type_id = t.event_type_id
)

SELECT
    ValidationStatus,
    COUNT_BIG(*) AS RecordCount

FROM EventValidation

GROUP BY ValidationStatus

ORDER BY RecordCount DESC;
GO