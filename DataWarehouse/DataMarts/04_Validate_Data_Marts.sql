USE AfghanistanWeatherDW;
GO

SELECT
    'TemperatureMart' AS DataMart,
    COUNT_BIG(*) AS TotalRecords
FROM mart.TemperatureMart

UNION ALL

SELECT 'HumidityMart', COUNT_BIG(*)
FROM mart.HumidityMart

UNION ALL

SELECT 'RainfallMart', COUNT_BIG(*)
FROM mart.RainfallMart

UNION ALL

SELECT 'WindSpeedMart', COUNT_BIG(*)
FROM mart.WindSpeedMart

UNION ALL

SELECT 'PressureMart', COUNT_BIG(*)
FROM mart.PressureMart;
GO



SELECT
    'TemperatureMart' AS DataMart,
    SUM(ObservationCount) AS TotalObservations,
    SUM(ValidCount) AS ValidMeasurements,
    SUM(MissingCount) AS MissingMeasurements
FROM mart.TemperatureMart

UNION ALL

SELECT
    'HumidityMart',
    SUM(ObservationCount),
    SUM(ValidCount),
    SUM(MissingCount)
FROM mart.HumidityMart

UNION ALL

SELECT
    'RainfallMart',
    SUM(ObservationCount),
    SUM(ValidCount),
    SUM(MissingCount)
FROM mart.RainfallMart

UNION ALL

SELECT
    'WindSpeedMart',
    SUM(ObservationCount),
    SUM(ValidCount),
    SUM(MissingCount)
FROM mart.WindSpeedMart

UNION ALL

SELECT
    'PressureMart',
    SUM(ObservationCount),
    SUM(ValidCount),
    SUM(MissingCount)
FROM mart.PressureMart;
GO


WITH GoldTotals AS
(
    SELECT
        SUM(Temperature) AS TemperatureSum,
        SUM(Humidity) AS HumiditySum,
        SUM(Rainfall) AS RainfallSum,
        SUM(WindSpeed) AS WindSpeedSum,
        SUM(AtmosphericPressure) AS PressureSum

    FROM gold.FactWeatherObservation
)

SELECT
    'Temperature' AS MeasureName,
    TemperatureSum AS GoldTotal,
    (SELECT SUM(TemperatureSum)
     FROM mart.TemperatureMart) AS MartTotal,

    TemperatureSum -
    (SELECT SUM(TemperatureSum)
     FROM mart.TemperatureMart) AS Difference

FROM GoldTotals

UNION ALL

SELECT
    'Humidity',
    HumiditySum,
    (SELECT SUM(HumiditySum)
     FROM mart.HumidityMart),

    HumiditySum -
    (SELECT SUM(HumiditySum)
     FROM mart.HumidityMart)

FROM GoldTotals

UNION ALL

SELECT
    'Rainfall',
    RainfallSum,
    (SELECT SUM(TotalRainfall)
     FROM mart.RainfallMart),

    RainfallSum -
    (SELECT SUM(TotalRainfall)
     FROM mart.RainfallMart)

FROM GoldTotals

UNION ALL

SELECT
    'WindSpeed',
    WindSpeedSum,
    (SELECT SUM(WindSpeedSum)
     FROM mart.WindSpeedMart),

    WindSpeedSum -
    (SELECT SUM(WindSpeedSum)
     FROM mart.WindSpeedMart)

FROM GoldTotals

UNION ALL

SELECT
    'AtmosphericPressure',
    PressureSum,
    (SELECT SUM(PressureSum)
     FROM mart.PressureMart),

    PressureSum -
    (SELECT SUM(PressureSum)
     FROM mart.PressureMart)

FROM GoldTotals;
GO

WITH MartEvents AS
(
    SELECT
        1 AS EventTypeID,
        SUM(ExtremeHeatCount) AS TotalEvents
    FROM mart.TemperatureMart

    UNION ALL

    SELECT 2, SUM(ExtremeColdCount)
    FROM mart.TemperatureMart

    UNION ALL

    SELECT 3, SUM(HeavyRainfallCount)
    FROM mart.RainfallMart

    UNION ALL

    SELECT 4, SUM(StrongWindCount)
    FROM mart.WindSpeedMart
),

SilverEvents AS
(
    SELECT
        event_type_id,
        COUNT_BIG(*) AS TotalEvents

    FROM silver.ExtremeWeatherEvent

    GROUP BY event_type_id
)

SELECT
    t.event_type_name AS EventType,
    s.TotalEvents AS SilverEvents,
    m.TotalEvents AS MartEvents,
    s.TotalEvents - m.TotalEvents AS Difference

FROM silver.ExtremeEventType AS t

INNER JOIN SilverEvents AS s
    ON t.event_type_id = s.event_type_id

INNER JOIN MartEvents AS m
    ON t.event_type_id = m.EventTypeID

ORDER BY t.event_type_id;
GO

WITH AllMarts AS
(
    SELECT
        'TemperatureMart' AS DataMart,
        StationKey, DateKey,
        ObservationCount, ValidCount, MissingCount
    FROM mart.TemperatureMart

    UNION ALL

    SELECT
        'HumidityMart',
        StationKey, DateKey,
        ObservationCount, ValidCount, MissingCount
    FROM mart.HumidityMart

    UNION ALL

    SELECT
        'RainfallMart',
        StationKey, DateKey,
        ObservationCount, ValidCount, MissingCount
    FROM mart.RainfallMart

    UNION ALL

    SELECT
        'WindSpeedMart',
        StationKey, DateKey,
        ObservationCount, ValidCount, MissingCount
    FROM mart.WindSpeedMart

    UNION ALL

    SELECT
        'PressureMart',
        StationKey, DateKey,
        ObservationCount, ValidCount, MissingCount
    FROM mart.PressureMart
)

SELECT
    DataMart,

    SUM(CASE
        WHEN ObservationCount NOT BETWEEN 1 AND 24
        THEN 1 ELSE 0
    END) AS InvalidDailyCounts,

    SUM(CASE
        WHEN ValidCount + MissingCount <> ObservationCount
          OR ValidCount < 0
          OR MissingCount < 0
        THEN 1 ELSE 0
    END) AS InvalidMeasurementCounts

FROM AllMarts

GROUP BY DataMart;
GO



SELECT
    COUNT_BIG(*) AS CrossMartMismatches

FROM mart.TemperatureMart AS t

FULL OUTER JOIN mart.HumidityMart AS h
    ON t.StationKey = h.StationKey
   AND t.DateKey = h.DateKey

FULL OUTER JOIN mart.RainfallMart AS r
    ON t.StationKey = r.StationKey
   AND t.DateKey = r.DateKey

FULL OUTER JOIN mart.WindSpeedMart AS w
    ON t.StationKey = w.StationKey
   AND t.DateKey = w.DateKey

FULL OUTER JOIN mart.PressureMart AS p
    ON t.StationKey = p.StationKey
   AND t.DateKey = p.DateKey

WHERE
       t.StationKey IS NULL
    OR h.StationKey IS NULL
    OR r.StationKey IS NULL
    OR w.StationKey IS NULL
    OR p.StationKey IS NULL

    OR t.LocationKey <> h.LocationKey
    OR t.LocationKey <> r.LocationKey
    OR t.LocationKey <> w.LocationKey
    OR t.LocationKey <> p.LocationKey

    OR t.ObservationCount <> h.ObservationCount
    OR t.ObservationCount <> r.ObservationCount
    OR t.ObservationCount <> w.ObservationCount
    OR t.ObservationCount <> p.ObservationCount;
GO