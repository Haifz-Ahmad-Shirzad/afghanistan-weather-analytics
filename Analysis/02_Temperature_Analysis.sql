SELECT
    l.Province_name AS Province,

    CAST(SUM(t.TemperatureSum)
        / NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgTemperature,

    MIN(t.MinTemperature) AS LowestTemperature,
    MAX(t.MaxTemperature) AS HighestTemperature

FROM mart.TemperatureMart AS t

JOIN gold.DimLocation AS l
    ON t.LocationKey = l.LocationKey

GROUP BY l.Province_name

ORDER BY AvgTemperature DESC;
GO


SELECT
    d.MonthNumber,
    d.MonthName,

    CAST(SUM(t.TemperatureSum)
        / NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgTemperature,

    MIN(t.MinTemperature) AS MinTemperature,
    MAX(t.MaxTemperature) AS MaxTemperature

FROM mart.TemperatureMart AS t

JOIN gold.DimDate AS d
    ON t.DateKey = d.DateKey

GROUP BY
    d.MonthNumber,
    d.MonthName

ORDER BY d.MonthNumber;
GO

SELECT
    d.SeasonName,

    CAST(SUM(t.TemperatureSum)
        / NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgTemperature,

    SUM(t.ExtremeHeatCount) AS ExtremeHeatEvents,
    SUM(t.ExtremeColdCount) AS ExtremeColdEvents

FROM mart.TemperatureMart AS t

JOIN gold.DimDate AS d
    ON t.DateKey = d.DateKey

GROUP BY d.SeasonName

ORDER BY AvgTemperature DESC;
GO


