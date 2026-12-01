SELECT
    l.Province_name AS Province,

    CAST(SUM(p.PressureSum)
        / NULLIF(SUM(p.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgPressure,

    MIN(p.MinPressure) AS MinPressure,
    MAX(p.MaxPressure) AS MaxPressure

FROM mart.PressureMart AS p

JOIN gold.DimLocation AS l
    ON p.LocationKey = l.LocationKey

GROUP BY l.Province_name

ORDER BY AvgPressure DESC;
GO





SELECT
    d.MonthNumber,
    d.MonthName,

    CAST(SUM(p.PressureSum)
        / NULLIF(SUM(p.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgPressure

FROM mart.PressureMart AS p

JOIN gold.DimDate AS d
    ON p.DateKey = d.DateKey

GROUP BY
    d.MonthNumber,
    d.MonthName

ORDER BY d.MonthNumber;
GO




