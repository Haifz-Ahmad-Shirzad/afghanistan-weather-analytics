USE AfghanistanWeatherOLTP;
GO

SELECT
    s.station_id,
    s.station_name,
    d.district_name,
    p.province_name,
    s.latitude,
    s.longitude,
    s.elevation
FROM dbo.WeatherStation AS s
INNER JOIN dbo.District AS d
    ON s.district_id = d.district_id
INNER JOIN dbo.Province AS p
    ON d.province_id = p.province_id
ORDER BY s.station_id;



-- Query 2: Weather station distribution by province

SELECT
    p.province_id,
    p.province_name,
    COUNT(s.station_id) AS TotalStations
FROM dbo.Province AS p
LEFT JOIN dbo.District AS d
    ON p.province_id = d.province_id
LEFT JOIN dbo.WeatherStation AS s
    ON d.district_id = s.district_id
GROUP BY
    p.province_id,
    p.province_name
ORDER BY
    TotalStations DESC,
    p.province_name ASC;





    -- Query 3: Weather observations by province

SELECT
    p.province_name,
    COUNT_BIG(o.observation_id) AS TotalObservations

FROM dbo.Province AS p

LEFT JOIN dbo.District AS d
    ON p.province_id = d.province_id

LEFT JOIN dbo.WeatherStation AS s
    ON d.district_id = s.district_id

LEFT JOIN dbo.WeatherObservation AS o
    ON s.station_id = o.station_id

GROUP BY
    p.province_id,
    p.province_name

ORDER BY
    TotalObservations DESC;



    -- Query 4: Annual weather observation distribution

WITH ParsedObservations AS
(
    SELECT
        observation_id,
        COALESCE(
            TRY_CONVERT(
                DATETIME2(0),
                observation_datetime,
                120
            ),
            TRY_CONVERT(
                DATETIME2(0),
                observation_datetime,
                103
            )
        ) AS ObservationTime

    FROM dbo.WeatherObservation
)

SELECT
    YEAR(ObservationTime) AS ObservationYear,
    COUNT_BIG(*) AS TotalObservations

FROM ParsedObservations

WHERE ObservationTime IS NOT NULL

GROUP BY YEAR(ObservationTime)

ORDER BY ObservationYear;




-- Query 5: Average temperature by province

WITH NormalizedTemperature AS
(
    SELECT
        station_id,

        CASE
            WHEN temperature_unit = 'F'
            THEN
                (TRY_CAST(temperature AS DECIMAL(10,2))
                 - 32) * 5.0 / 9.0

            WHEN temperature_unit = 'C'
            THEN TRY_CAST(temperature AS DECIMAL(10,2))

            ELSE NULL
        END AS TemperatureC

    FROM dbo.WeatherObservation
)

SELECT
    p.province_name,

    CAST(AVG(o.TemperatureC)
        AS DECIMAL(10,2)) AS AvgTemperature,

    CAST(MIN(o.TemperatureC)
        AS DECIMAL(10,2)) AS MinTemperature,

    CAST(MAX(o.TemperatureC)
        AS DECIMAL(10,2)) AS MaxTemperature,

    COUNT_BIG(o.TemperatureC) AS ValidMeasurements

FROM NormalizedTemperature AS o

INNER JOIN dbo.WeatherStation AS s
    ON o.station_id = s.station_id

INNER JOIN dbo.District AS d
    ON s.district_id = d.district_id

INNER JOIN dbo.Province AS p
    ON d.province_id = p.province_id

WHERE o.TemperatureC BETWEEN -40 AND 55

GROUP BY p.province_name

ORDER BY AvgTemperature DESC;



-- Query 6: Rainfall analysis by province

WITH ParsedRainfall AS
(
    SELECT
        station_id,
        TRY_CAST(rainfall AS DECIMAL(10,2))
            AS RainfallMM
    FROM dbo.WeatherObservation
)

SELECT
    p.province_name,

    CAST(AVG(o.RainfallMM)
        AS DECIMAL(10,2)) AS AvgHourlyRainfall,

    CAST(SUM(o.RainfallMM)
        AS DECIMAL(18,2)) AS TotalStationRainfall,

    MAX(o.RainfallMM) AS MaxHourlyRainfall,

    COUNT_BIG(o.RainfallMM) AS ValidMeasurements,

    COUNT_BIG(CASE
        WHEN o.RainfallMM >= 15
        THEN 1 END) AS HeavyRainfallRecords

FROM ParsedRainfall AS o

INNER JOIN dbo.WeatherStation AS s
    ON o.station_id = s.station_id

INNER JOIN dbo.District AS d
    ON s.district_id = d.district_id

INNER JOIN dbo.Province AS p
    ON d.province_id = p.province_id

WHERE o.RainfallMM >= 0

GROUP BY p.province_name

ORDER BY AvgHourlyRainfall DESC;




-- Query 7: Humidity analysis by province

WITH ParsedHumidity AS
(
    SELECT
        station_id,
        TRY_CAST(humidity AS DECIMAL(10,2))
            AS HumidityPercent
    FROM dbo.WeatherObservation
)

SELECT
    p.province_name,

    CAST(AVG(o.HumidityPercent)
        AS DECIMAL(10,2)) AS AvgHumidity,

    MIN(o.HumidityPercent) AS MinHumidity,

    MAX(o.HumidityPercent) AS MaxHumidity,

    COUNT_BIG(o.HumidityPercent)
        AS ValidMeasurements,

    COUNT_BIG(CASE
        WHEN o.HumidityPercent >= 80
        THEN 1 END) AS HighHumidityRecords

FROM ParsedHumidity AS o

INNER JOIN dbo.WeatherStation AS s
    ON o.station_id = s.station_id

INNER JOIN dbo.District AS d
    ON s.district_id = d.district_id

INNER JOIN dbo.Province AS p
    ON d.province_id = p.province_id

WHERE o.HumidityPercent BETWEEN 0 AND 100

GROUP BY p.province_name

ORDER BY AvgHumidity DESC;


-- Query 8: Wind speed analysis by province

WITH ParsedWindSpeed AS
(
    SELECT
        station_id,
        TRY_CAST(wind_speed AS DECIMAL(10,2))
            AS WindSpeedKMH
    FROM dbo.WeatherObservation
)

SELECT
    p.province_name,

    CAST(AVG(o.WindSpeedKMH)
        AS DECIMAL(10,2)) AS AvgWindSpeed,

    MIN(o.WindSpeedKMH) AS MinWindSpeed,

    MAX(o.WindSpeedKMH) AS MaxWindSpeed,

    COUNT_BIG(o.WindSpeedKMH)
        AS ValidMeasurements,

    COUNT_BIG(CASE
        WHEN o.WindSpeedKMH >= 50
        THEN 1 END) AS StrongWindRecords

FROM ParsedWindSpeed AS o

INNER JOIN dbo.WeatherStation AS s
    ON o.station_id = s.station_id

INNER JOIN dbo.District AS d
    ON s.district_id = d.district_id

INNER JOIN dbo.Province AS p
    ON d.province_id = p.province_id

WHERE o.WindSpeedKMH >= 0

GROUP BY p.province_name

ORDER BY AvgWindSpeed DESC;



-- Query 9: Atmospheric pressure analysis by province

WITH ParsedPressure AS
(
    SELECT
        station_id,
        TRY_CAST(atmospheric_pressure AS DECIMAL(10,2))
            AS PressureHPa
    FROM dbo.WeatherObservation
)

SELECT
    p.province_name,

    CAST(AVG(o.PressureHPa)
        AS DECIMAL(10,2)) AS AvgPressure,

    MIN(o.PressureHPa) AS MinPressure,

    MAX(o.PressureHPa) AS MaxPressure,

    COUNT_BIG(o.PressureHPa)
        AS ValidMeasurements,

    COUNT_BIG(CASE
        WHEN o.PressureHPa < 950
        THEN 1 END) AS LowPressureRecords,

    COUNT_BIG(CASE
        WHEN o.PressureHPa >= 1020
        THEN 1 END) AS HighPressureRecords

FROM ParsedPressure AS o

INNER JOIN dbo.WeatherStation AS s
    ON o.station_id = s.station_id

INNER JOIN dbo.District AS d
    ON s.district_id = d.district_id

INNER JOIN dbo.Province AS p
    ON d.province_id = p.province_id

WHERE o.PressureHPa BETWEEN 900 AND 1030

GROUP BY p.province_name

ORDER BY AvgPressure DESC;



-- Query 10: Extreme weather event distribution

SELECT
    t.event_type_id,
    t.event_type_name,

    COUNT_BIG(e.event_id) AS TotalEvents,

    CAST(
        COUNT_BIG(e.event_id) * 100.0 /
        NULLIF(
            (SELECT COUNT_BIG(*)
             FROM dbo.ExtremeWeatherEvent),
            0
        )
        AS DECIMAL(6,2)
    ) AS PercentageOfRawEvents

FROM dbo.ExtremeEventType AS t

LEFT JOIN dbo.ExtremeWeatherEvent AS e
    ON t.event_type_id = e.event_type_id

GROUP BY
    t.event_type_id,
    t.event_type_name

ORDER BY TotalEvents DESC;