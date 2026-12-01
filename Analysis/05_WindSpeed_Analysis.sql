SELECT
    l.Province_name AS Province,

    CAST(SUM(w.WindSpeedSum)
        / NULLIF(SUM(w.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgWindSpeed,

    MAX(w.MaxWindSpeed) AS HighestWindSpeed,

    SUM(w.StrongWindCount) AS StrongWindEvents

FROM mart.WindSpeedMart AS w

JOIN gold.DimLocation AS l
    ON w.LocationKey = l.LocationKey

GROUP BY l.Province_name

ORDER BY AvgWindSpeed DESC;
GO


SELECT
    d.SeasonName,

    CAST(SUM(w.WindSpeedSum)
        / NULLIF(SUM(w.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgWindSpeed,

    MAX(w.MaxWindSpeed) AS HighestWindSpeed,

    SUM(w.StrongWindCount) AS StrongWindEvents

FROM mart.WindSpeedMart AS w

JOIN gold.DimDate AS d
    ON w.DateKey = d.DateKey

GROUP BY d.SeasonName

ORDER BY AvgWindSpeed DESC;
GO

