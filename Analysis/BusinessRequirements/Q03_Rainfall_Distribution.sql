-- Q3.1 — Accumulated rainfall by province

SELECT
    l.Province_name AS Province,
    COUNT(DISTINCT r.StationKey) AS TotalStations,
    SUM(r.TotalRainfall) AS AccumulatedRainfall,

    CAST(
        SUM(r.TotalRainfall) /
        NULLIF(
            SUM(CASE WHEN r.ValidCount > 0
                     THEN 1 ELSE 0 END), 0
        )
        AS DECIMAL(12,2)
    ) AS AvgDailyStationRainfall

FROM mart.RainfallMart r
JOIN gold.DimLocation l
    ON r.LocationKey = l.LocationKey

GROUP BY l.Province_name
ORDER BY AccumulatedRainfall DESC;


-- Q3.2 — Accumulated rainfall by district


SELECT
    l.Province_name AS Province,
    l.DistrictID,
    l.DistrictName AS District,
    COUNT(DISTINCT r.StationKey) AS TotalStations,
    SUM(r.TotalRainfall) AS AccumulatedRainfall

FROM mart.RainfallMart r
JOIN gold.DimLocation l
    ON r.LocationKey = l.LocationKey

GROUP BY
    l.Province_name,
    l.DistrictID,
    l.DistrictName

ORDER BY AccumulatedRainfall DESC;


