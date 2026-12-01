--Q9.1 — Provincial extreme event frequency and rate

WITH DailyEvents AS
(
    SELECT
        t.LocationKey,
        t.StationKey,
        t.ObservationCount,

        t.ExtremeHeatCount +
        t.ExtremeColdCount +
        r.HeavyRainfallCount +
        w.StrongWindCount AS TotalEvents

    FROM mart.TemperatureMart t

    JOIN mart.RainfallMart r
        ON t.StationKey = r.StationKey
        AND t.DateKey = r.DateKey

    JOIN mart.WindSpeedMart w
        ON t.StationKey = w.StationKey
        AND t.DateKey = w.DateKey
)

SELECT
    l.Province_name AS Province,
    COUNT(DISTINCT e.StationKey) AS TotalStations,
    SUM(e.ObservationCount) AS TotalObservations,
    SUM(e.TotalEvents) AS TotalExtremeEvents,

    CAST(
        SUM(e.TotalEvents) * 1000.0 /
        NULLIF(SUM(e.ObservationCount), 0)
        AS DECIMAL(12,4)
    ) AS EventsPer1000Observations

FROM DailyEvents e
JOIN gold.DimLocation l
    ON e.LocationKey = l.LocationKey

GROUP BY l.Province_name
ORDER BY EventsPer1000Observations DESC;


-- Q9.2 — Weather station extreme event frequency and rate


SELECT
    s.StationID,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,

    SUM(t.ObservationCount) AS TotalObservations,

    SUM(
        t.ExtremeHeatCount +
        t.ExtremeColdCount +
        r.HeavyRainfallCount +
        w.StrongWindCount
    ) AS TotalExtremeEvents,

    CAST(
        SUM(
            t.ExtremeHeatCount +
            t.ExtremeColdCount +
            r.HeavyRainfallCount +
            w.StrongWindCount
        ) * 1000.0 /
        NULLIF(SUM(t.ObservationCount), 0)
        AS DECIMAL(12,4)
    ) AS EventsPer1000Observations

FROM mart.TemperatureMart t

JOIN mart.RainfallMart r
    ON t.StationKey = r.StationKey
    AND t.DateKey = r.DateKey

JOIN mart.WindSpeedMart w
    ON t.StationKey = w.StationKey
    AND t.DateKey = w.DateKey

JOIN gold.DimWeatherStation s
    ON t.StationKey = s.StationKey

JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey

GROUP BY
    s.StationID,
    s.StationName,
    l.Province_name,
    l.DistrictName

ORDER BY EventsPer1000Observations DESC;


