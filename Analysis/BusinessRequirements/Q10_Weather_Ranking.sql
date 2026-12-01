-- Q10.1 — Provincial ranking across all five measurements


WITH ProvinceWeather AS
(
    SELECT
        l.Province_name AS Province,

        CAST(
            SUM(t.TemperatureSum) /
            NULLIF(SUM(t.ValidCount), 0)
            AS DECIMAL(10,2)
        ) AS AvgTemperature,

        CAST(
            SUM(h.HumiditySum) /
            NULLIF(SUM(h.ValidCount), 0)
            AS DECIMAL(10,2)
        ) AS AvgHumidity,

        SUM(r.TotalRainfall) AS TotalRainfall,

        CAST(
            SUM(w.WindSpeedSum) /
            NULLIF(SUM(w.ValidCount), 0)
            AS DECIMAL(12,4)
        ) AS AvgWindSpeed,

        CAST(
            SUM(p.PressureSum) /
            NULLIF(SUM(p.ValidCount), 0)
            AS DECIMAL(12,2)
        ) AS AvgPressure,

        SUM(
            t.ExtremeHeatCount +
            t.ExtremeColdCount +
            r.HeavyRainfallCount +
            w.StrongWindCount
        ) AS TotalEvents

    FROM mart.TemperatureMart t

    JOIN mart.HumidityMart h
        ON t.StationKey = h.StationKey
        AND t.DateKey = h.DateKey

    JOIN mart.RainfallMart r
        ON t.StationKey = r.StationKey
        AND t.DateKey = r.DateKey

    JOIN mart.WindSpeedMart w
        ON t.StationKey = w.StationKey
        AND t.DateKey = w.DateKey

    JOIN mart.PressureMart p
        ON t.StationKey = p.StationKey
        AND t.DateKey = p.DateKey

    JOIN gold.DimLocation l
        ON t.LocationKey = l.LocationKey

    GROUP BY l.Province_name
)

SELECT
    *,

    RANK() OVER (
        ORDER BY AvgTemperature DESC
    ) AS TemperatureRank,

    RANK() OVER (
        ORDER BY AvgHumidity DESC
    ) AS HumidityRank,

    DENSE_RANK() OVER (
        ORDER BY TotalRainfall DESC
    ) AS RainfallRank,

    RANK() OVER (
        ORDER BY AvgWindSpeed DESC
    ) AS WindSpeedRank,

    RANK() OVER (
        ORDER BY AvgPressure DESC
    ) AS PressureRank,

    RANK() OVER (
        ORDER BY TotalEvents DESC
    ) AS ExtremeEventRank

FROM ProvinceWeather
ORDER BY TemperatureRank, Province;




--Q10.2 — Weather station ranking by all five measures and events


WITH StationWeather AS
(
    SELECT
        s.StationID,
        s.StationName,

        CAST(SUM(t.TemperatureSum) /
            NULLIF(SUM(t.ValidCount), 0)
            AS DECIMAL(10,2)) AS AvgTemperature,

        CAST(SUM(h.HumiditySum) /
            NULLIF(SUM(h.ValidCount), 0)
            AS DECIMAL(10,2)) AS AvgHumidity,

        SUM(r.TotalRainfall) AS TotalRainfall,

        CAST(SUM(w.WindSpeedSum) /
            NULLIF(SUM(w.ValidCount), 0)
            AS DECIMAL(12,4)) AS AvgWindSpeed,

        CAST(SUM(p.PressureSum) /
            NULLIF(SUM(p.ValidCount), 0)
            AS DECIMAL(12,2)) AS AvgPressure,

        SUM(
            t.ExtremeHeatCount +
            t.ExtremeColdCount +
            r.HeavyRainfallCount +
            w.StrongWindCount
        ) AS TotalEvents

    FROM mart.TemperatureMart t

    JOIN mart.HumidityMart h
        ON t.StationKey = h.StationKey
        AND t.DateKey = h.DateKey

    JOIN mart.RainfallMart r
        ON t.StationKey = r.StationKey
        AND t.DateKey = r.DateKey

    JOIN mart.WindSpeedMart w
        ON t.StationKey = w.StationKey
        AND t.DateKey = w.DateKey

    JOIN mart.PressureMart p
        ON t.StationKey = p.StationKey
        AND t.DateKey = p.DateKey

    JOIN gold.DimWeatherStation s
        ON t.StationKey = s.StationKey

    GROUP BY s.StationID, s.StationName
)

SELECT *,
    RANK() OVER (
        ORDER BY AvgTemperature DESC
    ) AS TemperatureRank,

    RANK() OVER (
        ORDER BY AvgHumidity DESC
    ) AS HumidityRank,

    DENSE_RANK() OVER (
        ORDER BY TotalRainfall DESC
    ) AS RainfallRank,

    RANK() OVER (
        ORDER BY AvgWindSpeed DESC
    ) AS WindSpeedRank,

    RANK() OVER (
        ORDER BY AvgPressure DESC
    ) AS PressureRank,

    RANK() OVER (
        ORDER BY TotalEvents DESC
    ) AS ExtremeEventRank

FROM StationWeather
ORDER BY TemperatureRank, StationID;


-- Q10.3 — Top ten hottest station-days using ROW_NUMBER

WITH RankedTemperature AS
(
    SELECT
        s.StationName,
        l.Province_name AS Province,
        d.FullDate,
        t.MaxTemperature,

        ROW_NUMBER() OVER (
            ORDER BY
                t.MaxTemperature DESC,
                t.StationKey,
                t.DateKey
        ) AS RowNumber

    FROM mart.TemperatureMart t
    JOIN gold.DimWeatherStation s
        ON t.StationKey = s.StationKey
    JOIN gold.DimLocation l
        ON t.LocationKey = l.LocationKey
    JOIN gold.DimDate d
        ON t.DateKey = d.DateKey

    WHERE t.MaxTemperature IS NOT NULL
)

SELECT *
FROM RankedTemperature
WHERE RowNumber <= 10
ORDER BY RowNumber;



-- Q10.4 — Provincial wind speed classification using NTILE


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
WindGroups AS
(
    SELECT
        Province,
        AvgWindSpeed,

        NTILE(4) OVER (
            ORDER BY AvgWindSpeed DESC, Province
        ) AS WindGroup

    FROM ProvinceWind
    WHERE AvgWindSpeed IS NOT NULL
)

SELECT
    Province,
    AvgWindSpeed,
    WindGroup,

    CASE WindGroup
        WHEN 1 THEN 'Highest'
        WHEN 2 THEN 'Upper Middle'
        WHEN 3 THEN 'Lower Middle'
        WHEN 4 THEN 'Lowest'
    END AS WindCategory

FROM WindGroups
ORDER BY WindGroup, AvgWindSpeed DESC;



