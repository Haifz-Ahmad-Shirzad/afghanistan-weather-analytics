USE AfghanistanWeatherDW;
GO

SELECT
    TableName,
    OLTPCount,
    BronzeCount,
    BronzeCount - OLTPCount AS Difference,
    CASE
        WHEN OLTPCount = BronzeCount THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus
FROM
(
    SELECT
        'Province' AS TableName,
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.Province) AS OLTPCount,
        (SELECT COUNT_BIG(*) FROM bronze.Province) AS BronzeCount

    UNION ALL

    SELECT
        'District',
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.District),
        (SELECT COUNT_BIG(*) FROM bronze.District)

    UNION ALL

    SELECT
        'WeatherStation',
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.WeatherStation),
        (SELECT COUNT_BIG(*) FROM bronze.WeatherStation)

    UNION ALL

    SELECT
        'WeatherCondition',
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.WeatherCondition),
        (SELECT COUNT_BIG(*) FROM bronze.WeatherCondition)

    UNION ALL

    SELECT
        'ExtremeEventType',
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.ExtremeEventType),
        (SELECT COUNT_BIG(*) FROM bronze.ExtremeEventType)

    UNION ALL

    SELECT
        'WeatherObservation',
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.WeatherObservation),
        (SELECT COUNT_BIG(*) FROM bronze.WeatherObservation)

    UNION ALL

    SELECT
        'ExtremeWeatherEvent',
        (SELECT COUNT_BIG(*) FROM AfghanistanWeatherOLTP.dbo.ExtremeWeatherEvent),
        (SELECT COUNT_BIG(*) FROM bronze.ExtremeWeatherEvent)

) AS RecordCounts;




SELECT
    SUM(RecordCount) AS TotalBronzeRecords
FROM
(
    SELECT COUNT_BIG(*) AS RecordCount
    FROM bronze.Province

    UNION ALL

    SELECT COUNT_BIG(*)
    FROM bronze.District

    UNION ALL

    SELECT COUNT_BIG(*)
    FROM bronze.WeatherStation

    UNION ALL

    SELECT COUNT_BIG(*)
    FROM bronze.WeatherCondition

    UNION ALL

    SELECT COUNT_BIG(*)
    FROM bronze.ExtremeEventType

    UNION ALL

    SELECT COUNT_BIG(*)
    FROM bronze.WeatherObservation

    UNION ALL

    SELECT COUNT_BIG(*)
    FROM bronze.ExtremeWeatherEvent

) AS BronzeCounts;