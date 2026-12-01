USE AfghanistanWeatherOLTP;
GO

SELECT
    SUM(CASE
        WHEN temperature IS NOT NULL
        AND TRY_CAST(temperature AS DECIMAL(10,2)) IS NULL
        THEN 1 ELSE 0 END) AS InvalidTemperature,

    SUM(CASE
        WHEN humidity IS NOT NULL
        AND TRY_CAST(humidity AS DECIMAL(10,2)) IS NULL
        THEN 1 ELSE 0 END) AS InvalidHumidity,

    SUM(CASE
        WHEN rainfall IS NOT NULL
        AND TRY_CAST(rainfall AS DECIMAL(10,2)) IS NULL
        THEN 1 ELSE 0 END) AS InvalidRainfall,

    SUM(CASE
        WHEN wind_speed IS NOT NULL
        AND TRY_CAST(wind_speed AS DECIMAL(10,2)) IS NULL
        THEN 1 ELSE 0 END) AS InvalidWindSpeed,

    SUM(CASE
        WHEN atmospheric_pressure IS NOT NULL
        AND TRY_CAST(atmospheric_pressure AS DECIMAL(10,2)) IS NULL
        THEN 1 ELSE 0 END) AS InvalidPressure

FROM dbo.WeatherObservation;



SELECT COUNT_BIG(*) AS InvalidStationReferences
FROM dbo.WeatherObservation AS o
LEFT JOIN dbo.WeatherStation AS s
    ON o.station_id = s.station_id
WHERE s.station_id IS NULL;


SELECT COUNT_BIG(*) AS InvalidConditionReferences
FROM dbo.WeatherObservation AS o
LEFT JOIN dbo.WeatherCondition AS c
    ON o.condition_id = c.condition_id
WHERE c.condition_id IS NULL;


SELECT COUNT_BIG(*) AS InvalidObservationReferences
FROM dbo.ExtremeWeatherEvent AS e
LEFT JOIN dbo.WeatherObservation AS o
    ON e.observation_id = o.observation_id
WHERE o.observation_id IS NULL;


SELECT COUNT_BIG(*) AS InvalidEventTypeReferences
FROM dbo.ExtremeWeatherEvent AS e
LEFT JOIN dbo.ExtremeEventType AS t
    ON e.event_type_id = t.event_type_id
WHERE t.event_type_id IS NULL;




SELECT
    COUNT_BIG(*) AS DuplicateGroups,
    SUM(RecordCount - 1) AS ExtraDuplicateRecords
FROM
(
    SELECT
        station_id,
        COUNT_BIG(*) AS RecordCount
    FROM dbo.WeatherObservation
    WHERE observation_datetime = 'Invalid Date'
    GROUP BY station_id
    HAVING COUNT_BIG(*) > 1
) AS Duplicates;


WITH ValidObservations AS
(
    SELECT
        o.station_id,

        COALESCE(
            TRY_CONVERT(
                DATETIME2(0),
                o.observation_datetime,
                120
            ),
            TRY_CONVERT(
                DATETIME2(0),
                o.observation_datetime,
                103
            )
        ) AS ObservationTime

    FROM dbo.WeatherObservation AS o

    INNER JOIN dbo.WeatherStation AS s
        ON o.station_id = s.station_id
)

SELECT
    COUNT_BIG(*) AS DuplicateGroups,
    SUM(RecordCount - 1) AS ExtraDuplicateRecords
FROM
(
    SELECT
        station_id,
        ObservationTime,
        COUNT_BIG(*) AS RecordCount
    FROM ValidObservations
    WHERE ObservationTime IS NOT NULL
    GROUP BY station_id, ObservationTime
    HAVING COUNT_BIG(*) > 1
) AS Duplicates;