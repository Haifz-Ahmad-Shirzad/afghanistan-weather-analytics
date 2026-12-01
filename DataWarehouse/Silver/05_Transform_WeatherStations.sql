/*
=====================================================
Project: Afghanistan Weather Data Warehouse
Layer: Silver
Script: 05_Transform_WeatherStations.sql
Purpose: Clean and load weather station records
Execution: Initial Silver ETL only
=====================================================
*/

USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Prevent repeated loading
    IF EXISTS (SELECT 1 FROM silver.WeatherStation)
        THROW 50001, 'Silver WeatherStation must be empty.', 1;

    -- Validate mandatory identifiers
    IF EXISTS (
        SELECT 1
        FROM bronze.WeatherStation AS b
        LEFT JOIN silver.District AS d
            ON b.district_id = d.district_id
        WHERE b.station_id IS NULL
           OR d.district_id IS NULL
    )
        THROW 50002, 'Invalid station identifiers or districts.', 1;

    DROP TABLE IF EXISTS #StationClean;

    -- 1. Transform raw station records
    SELECT
        b.station_id,
        b.district_id,

        b.station_name AS OriginalName,
        b.latitude AS OriginalLatitude,
        b.longitude AS OriginalLongitude,
        b.elevation AS OriginalElevation,

        CONCAT(
            'DWDM-SYN-',
            FORMAT(b.station_id, '000'),
            '-',
            d.district_name
        ) AS CleanName,

        CASE
            WHEN TRY_CONVERT(
                DECIMAL(9,6), NULLIF(TRIM(b.latitude), '')
            ) BETWEEN -90 AND 90
            THEN TRY_CONVERT(
                DECIMAL(9,6), NULLIF(TRIM(b.latitude), '')
            )
            ELSE NULL
        END AS CleanLatitude,

        CASE
            WHEN TRY_CONVERT(
                DECIMAL(9,6), NULLIF(TRIM(b.longitude), '')
            ) BETWEEN -180 AND 180
            THEN TRY_CONVERT(
                DECIMAL(9,6), NULLIF(TRIM(b.longitude), '')
            )
            ELSE NULL
        END AS CleanLongitude,

        TRY_CONVERT(
            DECIMAL(8,2),
            NULLIF(
                TRIM(
                    CASE
                        WHEN RIGHT(LOWER(TRIM(b.elevation)), 1) = 'm'
                        THEN LEFT(
                            TRIM(b.elevation),
                            LEN(TRIM(b.elevation)) - 1
                        )
                        ELSE TRIM(b.elevation)
                    END
                ),
                ''
            )
        ) AS CleanElevation

    INTO #StationClean

    FROM bronze.WeatherStation AS b
    INNER JOIN silver.District AS d
        ON b.district_id = d.district_id;

    -- 2. Audit station name transformations
    INSERT INTO silver.DataQualityAudit
    (
        source_table,
        source_record_id,
        column_name,
        issue_type,
        original_value,
        cleaned_value,
        action_taken
    )
    SELECT
        'WeatherStation',
        station_id,
        'station_name',

        CASE
            WHEN NULLIF(TRIM(OriginalName), '') IS NULL
                THEN 'MissingName'
            WHEN DATALENGTH(OriginalName)
                <> DATALENGTH(TRIM(OriginalName))
                THEN 'ExtraSpaces'
            WHEN CONVERT(VARBINARY(300), OriginalName)
                = CONVERT(VARBINARY(300), UPPER(OriginalName))
                THEN 'UppercaseName'
            ELSE 'NonStandardName'
        END,

        OriginalName,
        CleanName,
        'Standardized'

    FROM #StationClean

    WHERE OriginalName IS NULL
       OR CONVERT(VARBINARY(300), OriginalName)
          <> CONVERT(VARBINARY(300), CleanName);

    -- 3. Audit latitude issues
    INSERT INTO silver.DataQualityAudit
    (
        source_table,
        source_record_id,
        column_name,
        issue_type,
        original_value,
        cleaned_value,
        action_taken
    )
    SELECT
        'WeatherStation',
        station_id,
        'latitude',

        CASE
            WHEN NULLIF(TRIM(OriginalLatitude), '') IS NULL
                THEN 'MissingLatitude'
            ELSE 'InvalidLatitude'
        END,

        OriginalLatitude,
        NULL,

        CASE
            WHEN OriginalLatitude IS NULL
                THEN 'PreservedNULL'
            ELSE 'ConvertedToNULL'
        END

    FROM #StationClean
    WHERE CleanLatitude IS NULL;

    -- 4. Audit longitude issues
    INSERT INTO silver.DataQualityAudit
    (
        source_table,
        source_record_id,
        column_name,
        issue_type,
        original_value,
        cleaned_value,
        action_taken
    )
    SELECT
        'WeatherStation',
        station_id,
        'longitude',

        CASE
            WHEN NULLIF(TRIM(OriginalLongitude), '') IS NULL
                THEN 'MissingLongitude'
            ELSE 'InvalidLongitude'
        END,

        OriginalLongitude,
        NULL,

        CASE
            WHEN OriginalLongitude IS NULL
                THEN 'PreservedNULL'
            ELSE 'ConvertedToNULL'
        END

    FROM #StationClean
    WHERE CleanLongitude IS NULL;

    -- 5. Audit elevation issues
    INSERT INTO silver.DataQualityAudit
    (
        source_table,
        source_record_id,
        column_name,
        issue_type,
        original_value,
        cleaned_value,
        action_taken
    )
    SELECT
        'WeatherStation',
        station_id,
        'elevation',

        CASE
            WHEN NULLIF(TRIM(OriginalElevation), '') IS NULL
                THEN 'MissingElevation'
            WHEN CleanElevation IS NULL
                THEN 'InvalidElevation'
            ELSE 'ElevationUnitSuffix'
        END,

        OriginalElevation,
        CONVERT(NVARCHAR(500), CleanElevation),

        CASE
            WHEN OriginalElevation IS NULL
                THEN 'PreservedNULL'
            WHEN CleanElevation IS NULL
                THEN 'ConvertedToNULL'
            ELSE 'UnitSuffixRemoved'
        END

    FROM #StationClean

    WHERE CleanElevation IS NULL
       OR RIGHT(LOWER(TRIM(OriginalElevation)), 1) = 'm';

    -- 6. Load clean station records
    INSERT INTO silver.WeatherStation
    (
        station_id,
        station_name,
        district_id,
        latitude,
        longitude,
        elevation
    )
    SELECT
        station_id,
        CleanName,
        district_id,
        CleanLatitude,
        CleanLongitude,
        CleanElevation
    FROM #StationClean;

    -- 7. Validate record counts
    IF (SELECT COUNT_BIG(*) FROM silver.WeatherStation)
        <> (SELECT COUNT_BIG(*) FROM bronze.WeatherStation)
        THROW 50003, 'Station count validation failed.', 1;

    COMMIT TRANSACTION;

    PRINT 'Weather station ETL completed successfully.';

    DROP TABLE IF EXISTS #StationClean;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- 8. Bronze-to-Silver count reconciliation
SELECT
    (SELECT COUNT_BIG(*) FROM bronze.WeatherStation)
        AS BronzeRecords,

    (SELECT COUNT_BIG(*) FROM silver.WeatherStation)
        AS SilverRecords,

    (SELECT COUNT_BIG(*) FROM bronze.WeatherStation)
    -
    (SELECT COUNT_BIG(*) FROM silver.WeatherStation)
        AS Difference;
GO

-- 9. Review station data quality issues
SELECT
    column_name,
    issue_type,
    action_taken,
    COUNT_BIG(*) AS IssueCount
FROM silver.DataQualityAudit
WHERE source_table = 'WeatherStation'
GROUP BY
    column_name,
    issue_type,
    action_taken
ORDER BY column_name, issue_type;
GO

-- 10. Review missing geographical measurements
SELECT
    COUNT_BIG(*) AS TotalStations,
    COUNT_BIG(*) - COUNT_BIG(latitude) AS MissingLatitude,
    COUNT_BIG(*) - COUNT_BIG(longitude) AS MissingLongitude,
    COUNT_BIG(*) - COUNT_BIG(elevation) AS MissingElevation
FROM silver.WeatherStation;
GO