-- Q7.1 — Monthly, seasonal and annual extreme event counts


WITH DailyEvents AS
(
    SELECT
        t.DateKey,
        t.StationKey,
        t.ExtremeHeatCount,
        t.ExtremeColdCount,
        r.HeavyRainfallCount,
        w.StrongWindCount

    FROM mart.TemperatureMart t

    JOIN mart.RainfallMart r
        ON t.StationKey = r.StationKey
        AND t.DateKey = r.DateKey

    JOIN mart.WindSpeedMart w
        ON t.StationKey = w.StationKey
        AND t.DateKey = w.DateKey
)

SELECT
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    CASE
        WHEN GROUPING(d.MonthNumber) = 0
            THEN 'Monthly'
        WHEN GROUPING(d.SeasonName) = 0
            THEN 'Seasonal'
        ELSE 'Annual'
    END AS AnalysisLevel,

    SUM(e.ExtremeHeatCount) AS ExtremeHeat,
    SUM(e.ExtremeColdCount) AS ExtremeCold,
    SUM(e.HeavyRainfallCount) AS HeavyRainfall,
    SUM(e.StrongWindCount) AS StrongWind,

    SUM(
        e.ExtremeHeatCount +
        e.ExtremeColdCount +
        e.HeavyRainfallCount +
        e.StrongWindCount
    ) AS TotalExtremeEvents

FROM DailyEvents e
JOIN gold.DimDate d
    ON e.DateKey = d.DateKey

GROUP BY
    d.YearNumber,
    GROUPING SETS
    (
        (d.MonthNumber, d.MonthName),
        (d.SeasonName),
        ()
    )

ORDER BY [Year], AnalysisLevel,
         d.MonthNumber, Season;


-- 