-- Q11.1 — Weather condition frequency by province


SELECT
    l.Province_name AS Province,
    c.Condition_name AS WeatherCondition,
    COUNT_BIG(*) AS TotalObservations

FROM gold.FactWeatherObservation f

JOIN gold.DimLocation l
    ON f.LocationKey = l.LocationKey

JOIN gold.DimWeatherCondition c
    ON f.WeatherConditionKey =
       c.WeatherConditionKey

GROUP BY
    l.Province_name,
    c.Condition_name

ORDER BY Province, TotalObservations DESC;


-- Q11.2 — Most frequent weather condition in each province

WITH ConditionFrequency AS
(
    SELECT
        l.Province_name AS Province,
        c.Condition_name AS WeatherCondition,
        COUNT_BIG(*) AS TotalObservations

    FROM gold.FactWeatherObservation f

    JOIN gold.DimLocation l
        ON f.LocationKey = l.LocationKey

    JOIN gold.DimWeatherCondition c
        ON f.WeatherConditionKey =
           c.WeatherConditionKey

    WHERE c.Condition_name <> 'Unknown'

    GROUP BY
        l.Province_name,
        c.Condition_name
),
RankedConditions AS
(
    SELECT *,

        RANK() OVER (
            PARTITION BY Province
            ORDER BY TotalObservations DESC
        ) AS ConditionRank

    FROM ConditionFrequency
)

SELECT
    Province,
    WeatherCondition,
    TotalObservations

FROM RankedConditions
WHERE ConditionRank = 1
ORDER BY Province;




--Q11.3 — Weather condition frequency by district

SELECT
    l.Province_name AS Province,
    l.DistrictID,
    l.DistrictName AS District,
    c.Condition_name AS WeatherCondition,
    COUNT_BIG(*) AS TotalObservations

FROM gold.FactWeatherObservation f

JOIN gold.DimLocation l
    ON f.LocationKey = l.LocationKey

JOIN gold.DimWeatherCondition c
    ON f.WeatherConditionKey =
       c.WeatherConditionKey

GROUP BY
    l.Province_name,
    l.DistrictID,
    l.DistrictName,
    c.Condition_name

ORDER BY
    Province,
    District,
    TotalObservations DESC;

    