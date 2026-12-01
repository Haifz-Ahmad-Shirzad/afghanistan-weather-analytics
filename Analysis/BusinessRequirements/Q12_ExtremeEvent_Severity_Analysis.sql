--Q12.1 — Overall severity distribution


SELECT
    severity_level AS Severity,
    COUNT_BIG(*) AS TotalEvents,

    CAST(
        COUNT_BIG(*) * 100.0 /
        NULLIF(SUM(COUNT_BIG(*)) OVER (), 0)
        AS DECIMAL(6,2)
    ) AS SeverityPercentage

FROM silver.ExtremeWeatherEvent

GROUP BY severity_level
ORDER BY TotalEvents DESC;


--Q12.2 — Severity distribution by event type


SELECT
    et.event_type_name AS EventType,

    SUM(CASE
        WHEN e.severity_level = 'Moderate'
        THEN 1 ELSE 0
    END) AS ModerateEvents,

    SUM(CASE
        WHEN e.severity_level = 'High'
        THEN 1 ELSE 0
    END) AS HighEvents,

    SUM(CASE
        WHEN e.severity_level = 'Critical'
        THEN 1 ELSE 0
    END) AS CriticalEvents,

    COUNT_BIG(*) AS TotalEvents

FROM silver.ExtremeWeatherEvent e

JOIN silver.ExtremeEventType et
    ON e.event_type_id = et.event_type_id

GROUP BY et.event_type_name
ORDER BY TotalEvents DESC;



-- Q12.3 — Severity distribution by province

SELECT
    l.Province_name AS Province,
    e.severity_level AS Severity,
    COUNT_BIG(*) AS TotalEvents

FROM silver.ExtremeWeatherEvent e

JOIN gold.FactWeatherObservation f
    ON e.observation_id = f.Observation_id

JOIN gold.DimLocation l
    ON f.LocationKey = l.LocationKey

GROUP BY
    l.Province_name,
    e.severity_level

ORDER BY Province, TotalEvents DESC;


    