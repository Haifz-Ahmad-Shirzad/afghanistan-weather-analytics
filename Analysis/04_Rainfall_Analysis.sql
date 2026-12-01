SELECT
    l.Province_name AS Province,

    COUNT(DISTINCT r.StationKey) AS TotalStations,

    SUM(r.TotalRainfall) AS TotalStationRainfall,

    CAST(AVG(r.TotalRainfall)
        AS DECIMAL(12,2)) AS AvgDailyStationRainfall,

    MAX(r.TotalRainfall) AS HighestDailyRainfall,

    SUM(r.HeavyRainfallCount) AS HeavyRainfallEvents

FROM mart.RainfallMart AS r

JOIN gold.DimLocation AS l
    ON r.LocationKey = l.LocationKey

GROUP BY l.Province_name

ORDER BY AvgDailyStationRainfall DESC;
GO


SELECT
    d.MonthNumber,
    d.MonthName,

    SUM(r.TotalRainfall) AS TotalStationRainfall,

    CAST(AVG(r.TotalRainfall)
        AS DECIMAL(12,2)) AS AvgDailyStationRainfall,

    SUM(r.HeavyRainfallCount) AS HeavyRainfallEvents

FROM mart.RainfallMart AS r

JOIN gold.DimDate AS d
    ON r.DateKey = d.DateKey

GROUP BY
    d.MonthNumber,
    d.MonthName

ORDER BY d.MonthNumber;
GO


