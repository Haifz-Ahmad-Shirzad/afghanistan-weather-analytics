-- Q6.1 — Monthly atmospheric pressure by province


SELECT
    l.Province_name AS Province,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,

    CAST(
        SUM(p.PressureSum) /
        NULLIF(SUM(p.ValidCount), 0)
        AS DECIMAL(12,2)
    ) AS AvgPressure,

    MIN(p.MinPressure) AS MinPressure,
    MAX(p.MaxPressure) AS MaxPressure

FROM mart.PressureMart p
JOIN gold.DimLocation l
    ON p.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON p.DateKey = d.DateKey

GROUP BY
    l.Province_name,
    d.YearNumber,
    d.MonthNumber,
    d.MonthName

ORDER BY Province, [Year], d.MonthNumber;



-- Q6.2 — Seasonal atmospheric pressure by district

SELECT
    l.Province_name AS Province,
    l.DistrictID,
    l.DistrictName AS District,
    d.SeasonName AS Season,

    CAST(
        SUM(p.PressureSum) /
        NULLIF(SUM(p.ValidCount), 0)
        AS DECIMAL(12,2)
    ) AS AvgPressure

FROM mart.PressureMart p
JOIN gold.DimLocation l
    ON p.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON p.DateKey = d.DateKey

GROUP BY
    l.Province_name,
    l.DistrictID,
    l.DistrictName,
    d.SeasonName

ORDER BY Province, District, Season;


-- 