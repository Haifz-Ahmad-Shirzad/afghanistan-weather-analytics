SELECT
    l.Province_name AS Province,

    CAST(SUM(h.HumiditySum)
        / NULLIF(SUM(h.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgHumidity,

    MIN(h.MinHumidity) AS MinHumidity,
    MAX(h.MaxHumidity) AS MaxHumidity

FROM mart.HumidityMart AS h

JOIN gold.DimLocation AS l
    ON h.LocationKey = l.LocationKey

GROUP BY l.Province_name

ORDER BY AvgHumidity DESC;
GO


SELECT
    d.SeasonName,

    CAST(SUM(h.HumiditySum)
        / NULLIF(SUM(h.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgHumidity

FROM mart.HumidityMart AS h

JOIN gold.DimDate AS d
    ON h.DateKey = d.DateKey

GROUP BY d.SeasonName

ORDER BY AvgHumidity DESC;
GO


