--Q5.1 — Provincial wind speed comparison


SELECT
    l.Province_name AS Province,

    CAST(
        SUM(w.WindSpeedSum) /
        NULLIF(SUM(w.ValidCount), 0)
        AS DECIMAL(12,4)
    ) AS AvgWindSpeed,

    MIN(w.MinWindSpeed) AS MinWindSpeed,
    MAX(w.MaxWindSpeed) AS MaxWindSpeed,
    SUM(w.StrongWindCount) AS StrongWindEvents

FROM mart.WindSpeedMart w
JOIN gold.DimLocation l
    ON w.LocationKey = l.LocationKey

GROUP BY l.Province_name
ORDER BY AvgWindSpeed DESC;


-- Q5.2 — Highest and lowest average wind speed provinces

WITH ProvinceWind AS
(
    SELECT
        l.Province_name AS Province,

        CAST(
            SUM(w.WindSpeedSum) /
            NULLIF(SUM(w.ValidCount), 0)
            AS DECIMAL(12,4)
        ) AS AvgWindSpeed

    FROM mart.WindSpeedMart w
    JOIN gold.DimLocation l
        ON w.LocationKey = l.LocationKey

    GROUP BY l.Province_name
),
RankedWind AS
(
    SELECT *,
        RANK() OVER (
            ORDER BY AvgWindSpeed DESC
        ) AS HighestRank,

        RANK() OVER (
            ORDER BY AvgWindSpeed ASC
        ) AS LowestRank

    FROM ProvinceWind
)

SELECT
    Province,
    AvgWindSpeed,
    CASE
        WHEN HighestRank = 1 AND LowestRank = 1
            THEN 'Highest and Lowest'
        WHEN HighestRank = 1 THEN 'Highest'
        ELSE 'Lowest'
    END AS WindCategory

FROM RankedWind
WHERE HighestRank = 1 OR LowestRank = 1;


