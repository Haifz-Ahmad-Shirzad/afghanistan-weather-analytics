    -- Q8.1 — Event frequency and percentage


    WITH EventFrequency AS
(
    SELECT
        et.event_type_name AS EventType,
        COUNT_BIG(*) AS TotalEvents

    FROM silver.ExtremeWeatherEvent e
    JOIN silver.ExtremeEventType et
        ON e.event_type_id = et.event_type_id

    GROUP BY et.event_type_name
)

SELECT
    EventType,
    TotalEvents,

    CAST(
        TotalEvents * 100.0 /
        NULLIF(SUM(TotalEvents) OVER (), 0)
        AS DECIMAL(6,2)
    ) AS EventPercentage,

    RANK() OVER (
        ORDER BY TotalEvents DESC
    ) AS FrequencyRank

FROM EventFrequency
ORDER BY FrequencyRank;


