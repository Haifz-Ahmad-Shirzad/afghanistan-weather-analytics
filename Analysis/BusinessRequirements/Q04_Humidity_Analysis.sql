--Q4.1 — Average humidity by province and season

SELECT
    l.Province_name AS Province,
    d.SeasonName AS Season,

    CAST(
        SUM(h.HumiditySum) /
        NULLIF(SUM(h.ValidCount), 0)
        AS DECIMAL(10,2)
    ) AS AvgHumidity,

    MIN(h.MinHumidity) AS MinHumidity,
    MAX(h.MaxHumidity) AS MaxHumidity

FROM mart.HumidityMart h
JOIN gold.DimLocation l
    ON h.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON h.DateKey = d.DateKey

GROUP BY
    l.Province_name,
    d.SeasonName

ORDER BY Province, Season;


--  Q4.2 — Average humidity by district and season
SELECT
    l.Province_name AS Province,
    l.DistrictID,
    l.DistrictName AS District,
    d.SeasonName AS Season,

    CAST(
        SUM(h.HumiditySum) /
        NULLIF(SUM(h.ValidCount), 0)
        AS DECIMAL(10,2)
    ) AS AvgHumidity

FROM mart.HumidityMart h
JOIN gold.DimLocation l
    ON h.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON h.DateKey = d.DateKey

GROUP BY
    l.Province_name,
    l.DistrictID,
    l.DistrictName,
    d.SeasonName

ORDER BY Province, District, Season;


-- 