/*
=====================================================
Project: Afghanistan Weather Data Warehouse
Layer: Silver
Script: 04_Load_Reference_Data.sql
Purpose: Transform and load reference data
=====================================================
*/

USE AfghanistanWeatherDW;
GO

-- Reference data quality validation

SELECT
    'Province' AS TableName,
    COUNT_BIG(*) AS TotalRecords,

    COUNT_BIG
    (
        CASE
            WHEN province_id IS NULL
            OR NULLIF(TRIM(province_name), '') IS NULL
            THEN 1
        END
    ) AS InvalidRecords

FROM bronze.Province

UNION ALL

SELECT
    'District',
    COUNT_BIG(*),

    COUNT_BIG
    (
        CASE
            WHEN d.district_id IS NULL
            OR NULLIF(TRIM(d.district_name), '') IS NULL
            OR p.province_id IS NULL
            THEN 1
        END
    )

FROM bronze.District AS d

LEFT JOIN bronze.Province AS p
    ON d.province_id = p.province_id

UNION ALL

SELECT
    'WeatherCondition',
    COUNT_BIG(*),

    COUNT_BIG
    (
        CASE
            WHEN condition_id IS NULL
            OR NULLIF(TRIM(condition_name), '') IS NULL
            THEN 1
        END
    )

FROM bronze.WeatherCondition

UNION ALL

SELECT
    'ExtremeEventType',
    COUNT_BIG(*),

    COUNT_BIG
    (
        CASE
            WHEN event_type_id IS NULL
            OR NULLIF(TRIM(event_type_name), '') IS NULL
            THEN 1
        END
    )

FROM bronze.ExtremeEventType;
GO

USE AfghanistanWeatherDW;
GO

-- Validate duplicate business keys

SELECT
    'Province' AS TableName,
    COUNT_BIG(*) AS DuplicateGroups
FROM
(
    SELECT TRIM(province_name) AS ProvinceName
    FROM bronze.Province
    GROUP BY TRIM(province_name)
    HAVING COUNT_BIG(*) > 1
) AS p

UNION ALL

SELECT
    'District',
    COUNT_BIG(*)
FROM
(
    SELECT
        province_id,
        TRIM(district_name) AS DistrictName
    FROM bronze.District
    GROUP BY province_id, TRIM(district_name)
    HAVING COUNT_BIG(*) > 1
) AS d

UNION ALL

SELECT
    'WeatherCondition',
    COUNT_BIG(*)
FROM
(
    SELECT TRIM(condition_name) AS ConditionName
    FROM bronze.WeatherCondition
    GROUP BY TRIM(condition_name)
    HAVING COUNT_BIG(*) > 1
) AS c

UNION ALL

SELECT
    'ExtremeEventType',
    COUNT_BIG(*)
FROM
(
    SELECT TRIM(event_type_name) AS EventTypeName
    FROM bronze.ExtremeEventType
    GROUP BY TRIM(event_type_name)
    HAVING COUNT_BIG(*) > 1
) AS e;
GO

USE AfghanistanWeatherDW;
GO

-- Text normalization assessment

SELECT
    'Province' AS TableName,
    COUNT_BIG(*) AS TotalRecords,

    COUNT_BIG
    (
        CASE
            WHEN DATALENGTH(province_name)
                <> DATALENGTH(TRIM(province_name))
            THEN 1
        END
    ) AS NamesWithExtraSpaces,

    CAST(0 AS BIGINT) AS DescriptionsWithExtraSpaces,
    CAST(0 AS BIGINT) AS BlankDescriptions

FROM bronze.Province

UNION ALL

SELECT
    'District',
    COUNT_BIG(*),

    COUNT_BIG
    (
        CASE
            WHEN DATALENGTH(district_name)
                <> DATALENGTH(TRIM(district_name))
            THEN 1
        END
    ),

    CAST(0 AS BIGINT),
    CAST(0 AS BIGINT)

FROM bronze.District

UNION ALL

SELECT
    'WeatherCondition',
    COUNT_BIG(*),

    COUNT_BIG
    (
        CASE
            WHEN DATALENGTH(condition_name)
                <> DATALENGTH(TRIM(condition_name))
            THEN 1
        END
    ),

    COUNT_BIG
    (
        CASE
            WHEN DATALENGTH(description)
                <> DATALENGTH(TRIM(description))
            THEN 1
        END
    ),

    COUNT_BIG
    (
        CASE
            WHEN description IS NOT NULL
            AND NULLIF(TRIM(description), '') IS NULL
            THEN 1
        END
    )

FROM bronze.WeatherCondition

UNION ALL

SELECT
    'ExtremeEventType',
    COUNT_BIG(*),

    COUNT_BIG
    (
        CASE
            WHEN DATALENGTH(event_type_name)
                <> DATALENGTH(TRIM(event_type_name))
            THEN 1
        END
    ),

    COUNT_BIG
    (
        CASE
            WHEN DATALENGTH(description)
                <> DATALENGTH(TRIM(description))
            THEN 1
        END
    ),

    COUNT_BIG
    (
        CASE
            WHEN description IS NOT NULL
            AND NULLIF(TRIM(description), '') IS NULL
            THEN 1
        END
    )

FROM bronze.ExtremeEventType;
GO

USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Prevent accidental repeated loading

    IF EXISTS (SELECT 1 FROM silver.Province)
        OR EXISTS (SELECT 1 FROM silver.District)
        OR EXISTS (SELECT 1 FROM silver.WeatherCondition)
        OR EXISTS (SELECT 1 FROM silver.ExtremeEventType)

    BEGIN
        THROW 50001,
            'Silver reference tables must be empty before loading.',
            1;
    END;


    -- 1. Transform and load Province

    INSERT INTO silver.Province
    (
        province_id,
        province_name
    )
    SELECT
        province_id,
        TRIM(province_name)
    FROM bronze.Province;

    PRINT 'Province loaded: '
        + CAST(@@ROWCOUNT AS VARCHAR(20));


    -- 2. Transform and load District

    INSERT INTO silver.District
    (
        district_id,
        district_name,
        province_id
    )
    SELECT
        d.district_id,
        TRIM(d.district_name),
        d.province_id

    FROM bronze.District AS d

    INNER JOIN silver.Province AS p
        ON d.province_id = p.province_id;

    PRINT 'District loaded: '
        + CAST(@@ROWCOUNT AS VARCHAR(20));


    -- 3. Transform and load WeatherCondition

    INSERT INTO silver.WeatherCondition
    (
        condition_id,
        condition_name,
        description
    )
    SELECT
        condition_id,
        TRIM(condition_name),
        NULLIF(TRIM(description), '')
    FROM bronze.WeatherCondition;

    PRINT 'WeatherCondition loaded: '
        + CAST(@@ROWCOUNT AS VARCHAR(20));


    -- 4. Transform and load ExtremeEventType

    INSERT INTO silver.ExtremeEventType
    (
        event_type_id,
        event_type_name,
        description
    )
    SELECT
        event_type_id,
        TRIM(event_type_name),
        NULLIF(TRIM(description), '')
    FROM bronze.ExtremeEventType;

    PRINT 'ExtremeEventType loaded: '
        + CAST(@@ROWCOUNT AS VARCHAR(20));


    -- 5. Validate counts before committing

    IF (SELECT COUNT_BIG(*) FROM silver.Province) <> 34
        OR (SELECT COUNT_BIG(*) FROM silver.District) <> 401
        OR (SELECT COUNT_BIG(*) FROM silver.WeatherCondition) <> 8
        OR (SELECT COUNT_BIG(*) FROM silver.ExtremeEventType) <> 4

    BEGIN
        THROW 50002,
            'Reference data count validation failed.',
            1;
    END;


    COMMIT TRANSACTION;

    PRINT '========================================';
    PRINT 'Reference data ETL completed successfully.';
    PRINT 'Total reference records loaded: 447';
    PRINT '========================================';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

USE AfghanistanWeatherDW;
GO

-- Bronze-to-Silver reference data reconciliation

;WITH ReferenceCounts AS
(
    SELECT
        'Province' AS TableName,
        (SELECT COUNT_BIG(*) FROM bronze.Province)
            AS BronzeCount,
        (SELECT COUNT_BIG(*) FROM silver.Province)
            AS SilverCount

    UNION ALL

    SELECT
        'District',
        (SELECT COUNT_BIG(*) FROM bronze.District),
        (SELECT COUNT_BIG(*) FROM silver.District)

    UNION ALL

    SELECT
        'WeatherCondition',
        (SELECT COUNT_BIG(*) FROM bronze.WeatherCondition),
        (SELECT COUNT_BIG(*) FROM silver.WeatherCondition)

    UNION ALL

    SELECT
        'ExtremeEventType',
        (SELECT COUNT_BIG(*) FROM bronze.ExtremeEventType),
        (SELECT COUNT_BIG(*) FROM silver.ExtremeEventType)
)

SELECT
    TableName,
    BronzeCount,
    SilverCount,

    BronzeCount - SilverCount AS Difference,

    CASE
        WHEN BronzeCount = SilverCount THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus

FROM ReferenceCounts

ORDER BY TableName;
GO


USE AfghanistanWeatherDW;
GO

-- 1. Province content validation

SELECT
    'Province' AS TableName,
    COUNT_BIG(*) AS MismatchedRecords
FROM
(
    SELECT
        province_id,
        CONVERT(VARBINARY(200), TRIM(province_name))
            AS ProvinceName
    FROM bronze.Province

    EXCEPT

    SELECT
        province_id,
        CONVERT(VARBINARY(200), province_name)
            AS ProvinceName
    FROM silver.Province
) AS p

UNION ALL

-- 2. District content validation

SELECT
    'District',
    COUNT_BIG(*)
FROM
(
    SELECT
        district_id,
        CONVERT(VARBINARY(200), TRIM(district_name))
            AS DistrictName,
        province_id
    FROM bronze.District

    EXCEPT

    SELECT
        district_id,
        CONVERT(VARBINARY(200), district_name)
            AS DistrictName,
        province_id
    FROM silver.District
) AS d

UNION ALL

-- 3. WeatherCondition content validation

SELECT
    'WeatherCondition',
    COUNT_BIG(*)
FROM
(
    SELECT
        condition_id,
        CONVERT(VARBINARY(100), TRIM(condition_name))
            AS ConditionName,
        CONVERT(VARBINARY(510),
            NULLIF(TRIM(description), ''))
            AS ConditionDescription
    FROM bronze.WeatherCondition

    EXCEPT

    SELECT
        condition_id,
        CONVERT(VARBINARY(100), condition_name)
            AS ConditionName,
        CONVERT(VARBINARY(510), description)
            AS ConditionDescription
    FROM silver.WeatherCondition
) AS c

UNION ALL

-- 4. ExtremeEventType content validation

SELECT
    'ExtremeEventType',
    COUNT_BIG(*)
FROM
(
    SELECT
        event_type_id,
        CONVERT(VARBINARY(200), TRIM(event_type_name))
            AS EventTypeName,
        CONVERT(VARBINARY(510),
            NULLIF(TRIM(description), ''))
            AS EventTypeDescription
    FROM bronze.ExtremeEventType

    EXCEPT

    SELECT
        event_type_id,
        CONVERT(VARBINARY(200), event_type_name)
            AS EventTypeName,
        CONVERT(VARBINARY(510), description)
            AS EventTypeDescription
    FROM silver.ExtremeEventType
) AS e;
GO