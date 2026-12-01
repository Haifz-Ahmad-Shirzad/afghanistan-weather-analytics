--Q1.1 — Monthly average temperature by province

SELECT
    l.Province_name AS Province,
    d.MonthNumber,
    d.MonthName,
    CAST(
        SUM(t.TemperatureSum) /
        NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)
    ) AS AvgTemperature
FROM mart.TemperatureMart t
JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON t.DateKey = d.DateKey
GROUP BY
    l.Province_name,
    d.MonthNumber,
    d.MonthName
ORDER BY Province, d.MonthNumber;


--Q1.2 — Seasonal average temperature by province

SELECT
    l.Province_name AS Province,
    d.SeasonName AS Season,
    CAST(
        SUM(t.TemperatureSum) /
        NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)
    ) AS AvgTemperature
FROM mart.TemperatureMart t
JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON t.DateKey = d.DateKey
GROUP BY
    l.Province_name,
    d.SeasonName
ORDER BY Province, Season;


-- Q1.3 — Annual average temperature by province

SELECT
    l.Province_name AS Province,
    d.YearNumber AS [Year],
    CAST(
        SUM(t.TemperatureSum) /
        NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)
    ) AS AvgTemperature
FROM mart.TemperatureMart t
JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON t.DateKey = d.DateKey
GROUP BY
    l.Province_name,
    d.YearNumber
ORDER BY Province, [Year];


-- Q1.4 — Monthly, seasonal and annual temperature by district

SELECT
    l.Province_name AS Province,
    l.DistrictID,
    l.DistrictName AS District,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    CASE
        WHEN GROUPING(d.MonthNumber) = 0
            THEN 'Monthly'
        WHEN GROUPING(d.SeasonName) = 0
            THEN 'Seasonal'
        ELSE 'Annual'
    END AS AnalysisLevel,

    CAST(
        SUM(t.TemperatureSum) /
        NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)
    ) AS AvgTemperature

FROM mart.TemperatureMart t
JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey
JOIN gold.DimDate d
    ON t.DateKey = d.DateKey

GROUP BY
    l.Province_name,
    l.DistrictID,
    l.DistrictName,
    GROUPING SETS
    (
        (d.YearNumber, d.MonthNumber, d.MonthName),
        (d.YearNumber, d.SeasonName),
        (d.YearNumber)
    )

ORDER BY Province, District, [Year],
         AnalysisLevel, d.MonthNumber, Season;


