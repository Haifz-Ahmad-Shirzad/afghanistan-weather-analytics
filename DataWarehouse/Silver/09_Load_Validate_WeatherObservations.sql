USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    --------------------------------------------------
    -- 1. Pre-load safety checks
    --------------------------------------------------

    IF EXISTS (
        SELECT 1 FROM silver.WeatherObservation
    )
        THROW 50001,
            'Silver observations already exist.', 1;

    IF EXISTS (
        SELECT 1 FROM silver.ObservationDuplicateMap
    )
        THROW 50002,
            'Silver duplicate mappings already exist.', 1;

    IF EXISTS (
        SELECT 1 FROM silver.RejectedRecords
        WHERE source_table = 'WeatherObservation'
    )
        THROW 50003,
            'Observation rejection records already exist.', 1;

    IF EXISTS (
        SELECT 1 FROM silver.DataQualityAudit
        WHERE source_table = 'WeatherObservation'
    )
        THROW 50004,
            'Observation audit records already exist.', 1;

    --------------------------------------------------
    -- 2. Load cleaned observations
    --------------------------------------------------

    INSERT INTO silver.WeatherObservation
    (
        observation_id,
        station_id,
        observation_datetime,
        temperature,
        humidity,
        rainfall,
        wind_speed,
        atmospheric_pressure,
        condition_id,
        temperature_unit
    )
    SELECT
        observation_id,
        station_id,
        observation_datetime,
        temperature,
        humidity,
        rainfall,
        wind_speed,
        atmospheric_pressure,
        condition_id,
        temperature_unit

    FROM staging.WeatherObservation

    WHERE IsRejected = 0
      AND IsDuplicate = 0;

    PRINT 'Cleaned observations inserted.';

    --------------------------------------------------
    -- 3. Load rejected records
    --------------------------------------------------

    INSERT INTO silver.RejectedRecords
    (
        source_table,
        source_record_id,
        rejection_reason
    )
    SELECT
        'WeatherObservation',
        source_record_id,
        rejection_reason

    FROM staging.RejectedObservations;

    PRINT 'Rejected observations inserted.';

    --------------------------------------------------
    -- 4. Load duplicate mappings
    --------------------------------------------------

    INSERT INTO silver.ObservationDuplicateMap
    (
        duplicate_observation_id,
        canonical_observation_id
    )
    SELECT
        duplicate_observation_id,
        canonical_observation_id

    FROM staging.ObservationDuplicateMap;

    PRINT 'Duplicate mappings inserted.';

    --------------------------------------------------
    -- 5. Load data quality audit
    --------------------------------------------------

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
        source_table,
        source_record_id,
        column_name,
        issue_type,
        original_value,
        cleaned_value,
        action_taken

    FROM staging.ObservationAudit;

    PRINT 'Observation audit records inserted.';

    --------------------------------------------------
    -- 6. Validate before committing
    --------------------------------------------------

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.WeatherObservation
    ) <> 4379105
        THROW 50005,
            'Silver observation count mismatch.', 1;

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.RejectedRecords
        WHERE source_table = 'WeatherObservation'
    ) <> 3295
        THROW 50006,
            'Rejected observation count mismatch.', 1;

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.ObservationDuplicateMap
    ) <> 4382
        THROW 50007,
            'Duplicate mapping count mismatch.', 1;

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.DataQualityAudit
        WHERE source_table = 'WeatherObservation'
    ) <> 48206
        THROW 50008,
            'Observation audit count mismatch.', 1;

    COMMIT TRANSACTION;

    PRINT '---------------------------------------';
    PRINT 'SILVER OBSERVATION LOADING SUCCESSFUL';
    PRINT '4,379,105 cleaned observations loaded.';
    PRINT '3,295 rejected observations recorded.';
    PRINT '4,382 duplicate mappings loaded.';
    PRINT '48,206 observation audits loaded.';
    PRINT '---------------------------------------';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO




SELECT
    'WeatherObservation' AS TableName,
    COUNT_BIG(*) AS TotalRecords
FROM silver.WeatherObservation

UNION ALL

SELECT
    'RejectedObservations',
    COUNT_BIG(*)
FROM silver.RejectedRecords
WHERE source_table = 'WeatherObservation'

UNION ALL

SELECT
    'ObservationDuplicateMap',
    COUNT_BIG(*)
FROM silver.ObservationDuplicateMap

UNION ALL

SELECT
    'ObservationAudit',
    COUNT_BIG(*)
FROM silver.DataQualityAudit
WHERE source_table = 'WeatherObservation'

UNION ALL

SELECT
    'TotalDataQualityAudit',
    COUNT_BIG(*)
FROM silver.DataQualityAudit;
GO