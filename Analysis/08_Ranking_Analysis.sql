USE AfghanistanWeatherDW;
GO

WITH ProvinceTemperature AS
(
    SELECT
        l.Province_name AS Province,

        CAST(
            SUM(t.TemperatureSum)
            / NULLIF(SUM(t.ValidCount), 0)
            AS DECIMAL(10,2)
        ) AS AvgTemperature

    FROM mart.TemperatureMart AS t

    JOIN gold.DimLocation AS l
        ON t.LocationKey = l.LocationKey

    GROUP BY l.Province_name
)

SELECT
    Province,
    AvgTemperature,

    RANK() OVER
    (
        ORDER BY AvgTemperature DESC
    ) AS TemperatureRank

FROM ProvinceTemperature

ORDER BY TemperatureRank, Province;
GO


WITH ProvinceRainfall AS
(
    SELECT
        l.Province_name AS Province,

        CAST(
            AVG(r.TotalRainfall)
            AS DECIMAL(12,2)
        ) AS AvgDailyRainfall

    FROM mart.RainfallMart AS r

    JOIN gold.DimLocation AS l
        ON r.LocationKey = l.LocationKey

    GROUP BY l.Province_name
)

SELECT
    Province,
    AvgDailyRainfall,

    DENSE_RANK() OVER
    (
        ORDER BY AvgDailyRainfall DESC
    ) AS RainfallRank

FROM ProvinceRainfall

ORDER BY RainfallRank, Province;
GO


WITH RankedTemperature AS
(
    SELECT
        s.StationName,
        l.Province_name AS Province,
        d.FullDate,
        t.MaxTemperature,

        ROW_NUMBER() OVER
        (
            ORDER BY
                t.MaxTemperature DESC,
                t.StationKey,
                t.DateKey
        ) AS RowNumber

    FROM mart.TemperatureMart AS t

    JOIN gold.DimWeatherStation AS s
        ON t.StationKey = s.StationKey

    JOIN gold.DimLocation AS l
        ON t.LocationKey = l.LocationKey

    JOIN gold.DimDate AS d
        ON t.DateKey = d.DateKey

    WHERE t.MaxTemperature IS NOT NULL
)

SELECT *
FROM RankedTemperature
WHERE RowNumber <= 10
ORDER BY RowNumber;
GO


WITH ProvinceWind AS
(
    SELECT
        l.Province_name AS Province,

        CAST(
            SUM(w.WindSpeedSum)
            / NULLIF(SUM(w.ValidCount), 0)
            AS DECIMAL(10,4)
        ) AS AvgWindSpeed

    FROM mart.WindSpeedMart AS w

    JOIN gold.DimLocation AS l
        ON w.LocationKey = l.LocationKey

    GROUP BY l.Province_name
),

WindQuartiles AS
(
    SELECT
        Province,
        AvgWindSpeed,

        NTILE(4) OVER
        (
            ORDER BY AvgWindSpeed DESC, Province
        ) AS Quartile

    FROM ProvinceWind
)

SELECT
    Province,
    AvgWindSpeed,
    Quartile,

    CASE Quartile
        WHEN 1 THEN 'Highest relative wind speed'
        WHEN 2 THEN 'Upper-middle wind speed'
        WHEN 3 THEN 'Lower-middle wind speed'
        WHEN 4 THEN 'Lowest relative wind speed'
    END AS WindCategory

FROM WindQuartiles

ORDER BY Quartile, AvgWindSpeed DESC, Province;
GO


WITH ProvinceEvents AS
(
    SELECT
        l.Province_name AS Province,

        SUM(
            t.ExtremeHeatCount
            + t.ExtremeColdCount
            + r.HeavyRainfallCount
            + w.StrongWindCount
        ) AS TotalEvents,

        SUM(t.ObservationCount) AS TotalObservations

    FROM mart.TemperatureMart AS t

    JOIN mart.RainfallMart AS r
        ON t.StationKey = r.StationKey
       AND t.DateKey = r.DateKey

    JOIN mart.WindSpeedMart AS w
        ON t.StationKey = w.StationKey
       AND t.DateKey = w.DateKey

    JOIN gold.DimLocation AS l
        ON t.LocationKey = l.LocationKey

    GROUP BY l.Province_name
),

EventRates AS
(
    SELECT
        Province,
        TotalEvents,
        TotalObservations,

        CAST(
            1000.0 * TotalEvents
            / NULLIF(TotalObservations, 0)
            AS DECIMAL(12,4)
        ) AS EventsPer1000

    FROM ProvinceEvents
)

SELECT
    Province,
    TotalEvents,
    TotalObservations,
    EventsPer1000,

    RANK() OVER
    (
        ORDER BY EventsPer1000 DESC
    ) AS EventRateRank

FROM EventRates

ORDER BY EventRateRank, Province;
GO


