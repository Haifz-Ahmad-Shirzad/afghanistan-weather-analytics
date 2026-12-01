SELECT
    d.YearNumber AS [Year],

    SUM(t.ExtremeHeatCount) AS ExtremeHeat,

    SUM(t.ExtremeColdCount) AS ExtremeCold,

    SUM(r.HeavyRainfallCount) AS HeavyRainfall,

    SUM(w.StrongWindCount) AS StrongWind,

    SUM(
        t.ExtremeHeatCount
        + t.ExtremeColdCount
        + r.HeavyRainfallCount
        + w.StrongWindCount
    ) AS TotalEvents

FROM mart.TemperatureMart AS t

JOIN mart.RainfallMart AS r
    ON t.StationKey = r.StationKey
   AND t.DateKey = r.DateKey

JOIN mart.WindSpeedMart AS w
    ON t.StationKey = w.StationKey
   AND t.DateKey = w.DateKey

JOIN gold.DimDate AS d
    ON t.DateKey = d.DateKey

GROUP BY d.YearNumber

ORDER BY d.YearNumber;
GO



SELECT
    l.Province_name AS Province,

    SUM(t.ExtremeHeatCount) AS ExtremeHeat,
    SUM(t.ExtremeColdCount) AS ExtremeCold,
    SUM(r.HeavyRainfallCount) AS HeavyRainfall,
    SUM(w.StrongWindCount) AS StrongWind,

    SUM(
        t.ExtremeHeatCount
        + t.ExtremeColdCount
        + r.HeavyRainfallCount
        + w.StrongWindCount
    ) AS TotalEvents,

    CAST(
        1000.0 * SUM(
            t.ExtremeHeatCount
            + t.ExtremeColdCount
            + r.HeavyRainfallCount
            + w.StrongWindCount
        )
        / NULLIF(SUM(t.ObservationCount), 0)
        AS DECIMAL(10,2)
    ) AS EventsPer1000Observations

FROM mart.TemperatureMart AS t

JOIN mart.RainfallMart AS r
    ON t.StationKey = r.StationKey
   AND t.DateKey = r.DateKey

JOIN mart.WindSpeedMart AS w
    ON t.StationKey = w.StationKey
   AND t.DateKey = w.DateKey

JOIN gold.DimLocation AS l
    ON t.LocationKey = l.LocationKey

GROUP BY l.Province_name

ORDER BY EventsPer1000Observations DESC;
GO




