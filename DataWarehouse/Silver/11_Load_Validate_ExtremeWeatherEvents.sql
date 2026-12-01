USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF EXISTS (
        SELECT 1
        FROM staging.ExtremeWeatherEvent
        WHERE IsDuplicate = 1
    )
        THROW 50001, 'Events already deduplicated.', 1;

    ;WITH RankedEvents AS
    (
        SELECT
            event_id,

            ROW_NUMBER() OVER
            (
                PARTITION BY
                    observation_id,
                    event_type_id
                ORDER BY event_id
            ) AS RowNumber,

            MIN(event_id) OVER
            (
                PARTITION BY
                    observation_id,
                    event_type_id
            ) AS CanonicalID

        FROM staging.ExtremeWeatherEvent

        WHERE IsRejected = 0
    )

    UPDATE s

    SET
        s.IsDuplicate = 1,
        s.CanonicalEventID = r.CanonicalID

    FROM staging.ExtremeWeatherEvent AS s

    INNER JOIN RankedEvents AS r
        ON s.event_id = r.event_id

    WHERE r.RowNumber > 1;


    IF (
        SELECT COUNT_BIG(*)
        FROM staging.ExtremeWeatherEvent
        WHERE IsDuplicate = 1
    ) <> 874
        THROW 50002, 'Duplicate event count mismatch.', 1;


    IF (
        SELECT COUNT_BIG(*)
        FROM staging.ExtremeWeatherEvent
        WHERE IsRejected = 0
          AND IsDuplicate = 0
    ) <> 919029
        THROW 50003, 'Retained event count mismatch.', 1;

    COMMIT TRANSACTION;

    PRINT '874 duplicate events marked.';
    PRINT '919,029 events ready for Silver loading.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO



SELECT
    COUNT_BIG(*) AS DuplicateEvents,

    COUNT_BIG(CASE
        WHEN c.event_id IS NULL
          OR c.IsRejected = 1
          OR c.IsDuplicate = 1
          OR c.event_id >= d.event_id
          OR d.observation_id
             IS DISTINCT FROM c.observation_id
          OR d.event_type_id
             IS DISTINCT FROM c.event_type_id
        THEN 1 END) AS InvalidMappings,

    COUNT_BIG(CASE
        WHEN d.severity_level
             IS DISTINCT FROM c.severity_level
          OR d.description
             IS DISTINCT FROM c.description
          OR d.supporting_measurement
             IS DISTINCT FROM c.supporting_measurement
        THEN 1 END) AS ContentMismatches

FROM staging.ExtremeWeatherEvent AS d

LEFT JOIN staging.ExtremeWeatherEvent AS c
    ON d.CanonicalEventID = c.event_id

WHERE d.IsDuplicate = 1;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    --------------------------------------------------
    -- 1. Safety checks
    --------------------------------------------------

    IF EXISTS (
        SELECT 1
        FROM silver.ExtremeWeatherEvent
    )
        THROW 50004, 'Silver events already exist.', 1;

    IF EXISTS (
        SELECT 1
        FROM silver.DataQualityAudit
        WHERE source_table = 'ExtremeWeatherEvent'
    )
        THROW 50005, 'Event audit records already exist.', 1;

    IF EXISTS (
        SELECT 1
        FROM silver.RejectedRecords
        WHERE source_table = 'ExtremeWeatherEvent'
    )
        THROW 50006, 'Event rejections already exist.', 1;

    --------------------------------------------------
    -- 2. Load retained extreme weather events
    --------------------------------------------------

    INSERT INTO silver.ExtremeWeatherEvent
    (
        event_id,
        observation_id,
        event_type_id,
        severity_level,
        description
    )
    SELECT
        event_id,
        observation_id,
        event_type_id,
        severity_level,
        description

    FROM staging.ExtremeWeatherEvent

    WHERE IsRejected = 0
      AND IsDuplicate = 0;

    PRINT 'Cleaned extreme weather events inserted.';

    --------------------------------------------------
    -- 3. Load quarantined events
    --------------------------------------------------

    INSERT INTO silver.RejectedRecords
    (
        source_table,
        source_record_id,
        rejection_reason
    )
    SELECT
        'ExtremeWeatherEvent',
        event_id,
        RejectionReason

    FROM staging.ExtremeWeatherEvent

    WHERE IsRejected = 1;

    PRINT 'Rejected events recorded.';

    --------------------------------------------------
    -- 4. Generate rejection audits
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
        'ExtremeWeatherEvent',
        event_id,
        NULL,
        'RejectedEvent',
        RejectionReason,
        NULL,
        'Quarantined'

    FROM staging.ExtremeWeatherEvent

    WHERE IsRejected = 1;

    --------------------------------------------------
    -- 5. Generate severity normalization audits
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
        'ExtremeWeatherEvent',
        event_id,
        'severity_level',

        CASE
            WHEN NULLIF(TRIM(original_severity), '') IS NULL
                THEN 'MissingSeverity'

            WHEN normalized_severity IS NULL
                THEN 'InvalidSeverity'

            ELSE 'NonStandardSeverity'
        END,

        original_severity,

        COALESCE(
            normalized_severity,
            severity_level
        ),

        CASE
            WHEN normalized_severity IS NULL
                THEN 'DerivedFromMeasurement'
            ELSE 'Standardized'
        END

    FROM staging.ExtremeWeatherEvent

    WHERE IsRejected = 0

      AND
      (
          normalized_severity IS NULL

          OR CONVERT(VARBINARY(100), original_severity)
             IS DISTINCT FROM
             CONVERT(VARBINARY(100), normalized_severity)
      );

    --------------------------------------------------
    -- 6. Generate severity recalculation audits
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
        'ExtremeWeatherEvent',
        event_id,
        'severity_level',
        'SeverityMismatch',
        normalized_severity,
        severity_level,
        'Recalculated'

    FROM staging.ExtremeWeatherEvent

    WHERE IsRejected = 0
      AND normalized_severity IS NOT NULL
      AND normalized_severity <> severity_level;

    --------------------------------------------------
    -- 7. Generate description change audits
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
        'ExtremeWeatherEvent',
        event_id,
        'description',
        'DescriptionStandardization',
        original_description,
        description,
        'Regenerated'

    FROM staging.ExtremeWeatherEvent

    WHERE IsRejected = 0

      AND CONVERT(VARBINARY(510), original_description)
          IS DISTINCT FROM
          CONVERT(VARBINARY(510), description);

    --------------------------------------------------
    -- 8. Generate observation remapping audits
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
        'ExtremeWeatherEvent',
        event_id,
        'observation_id',
        'DuplicateObservationReference',

        CONVERT(NVARCHAR(500),
            original_observation_id),

        CONVERT(NVARCHAR(500),
            observation_id),

        'MappedToCanonical'

    FROM staging.ExtremeWeatherEvent

    WHERE IsRemapped = 1
      AND observation_id IS NOT NULL;

    --------------------------------------------------
    -- 9. Generate duplicate event audits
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
        'ExtremeWeatherEvent',
        event_id,
        'event_id',
        'DuplicateEvent',

        CONVERT(NVARCHAR(500), event_id),

        CONVERT(NVARCHAR(500), CanonicalEventID),

        'MappedToCanonical'

    FROM staging.ExtremeWeatherEvent

    WHERE IsDuplicate = 1;

    --------------------------------------------------
    -- 10. Validate before commit
    --------------------------------------------------

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.ExtremeWeatherEvent
    ) <> 919029
        THROW 50007, 'Silver event count mismatch.', 1;

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.RejectedRecords
        WHERE source_table = 'ExtremeWeatherEvent'
    ) <> 5286
        THROW 50008, 'Rejected event count mismatch.', 1;

    IF (
        SELECT COUNT_BIG(*)
        FROM silver.DataQualityAudit
        WHERE source_table = 'ExtremeWeatherEvent'
          AND issue_type = 'DuplicateEvent'
    ) <> 874
        THROW 50009, 'Duplicate event audit mismatch.', 1;

    COMMIT TRANSACTION;

    PRINT '---------------------------------------';
    PRINT 'SILVER EXTREME EVENT LOADING SUCCESSFUL';
    PRINT '919,029 cleaned events loaded.';
    PRINT '5,286 rejected events recorded.';
    PRINT '874 duplicate events audited.';
    PRINT '---------------------------------------';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


SELECT
    COUNT_BIG(*) AS TotalEvents,

    COUNT_BIG(CASE
        WHEN o.observation_id IS NULL
        THEN 1 END) AS InvalidObservationReferences,

    COUNT_BIG(CASE
        WHEN t.event_type_id IS NULL
        THEN 1 END) AS InvalidEventTypeReferences,

    COUNT_BIG(CASE
        WHEN e.severity_level NOT IN
        ('Low', 'Moderate', 'High', 'Critical')
        THEN 1 END) AS InvalidSeverity,

    COUNT_BIG(CASE
        WHEN NULLIF(TRIM(e.description), '') IS NULL
        THEN 1 END) AS MissingDescriptions

FROM silver.ExtremeWeatherEvent AS e

LEFT JOIN silver.WeatherObservation AS o
    ON e.observation_id = o.observation_id

LEFT JOIN silver.ExtremeEventType AS t
    ON e.event_type_id = t.event_type_id;
GO

SELECT
    COUNT_BIG(*) AS TotalEvents,

    COUNT_BIG(CASE
        WHEN t.event_type_name = 'Extreme Heat'
         AND (o.temperature < 45
              OR o.temperature IS NULL)
        THEN 1 END) AS InvalidHeatEvents,

    COUNT_BIG(CASE
        WHEN t.event_type_name = 'Extreme Cold'
         AND (o.temperature > -25
              OR o.temperature IS NULL)
        THEN 1 END) AS InvalidColdEvents,

    COUNT_BIG(CASE
        WHEN t.event_type_name = 'Heavy Rainfall'
         AND (o.rainfall < 15
              OR o.rainfall IS NULL)
        THEN 1 END) AS InvalidRainfallEvents,

    COUNT_BIG(CASE
        WHEN t.event_type_name = 'Strong Wind'
         AND (o.wind_speed < 50
              OR o.wind_speed IS NULL)
        THEN 1 END) AS InvalidWindEvents

FROM silver.ExtremeWeatherEvent AS e

INNER JOIN silver.WeatherObservation AS o
    ON e.observation_id = o.observation_id

INNER JOIN silver.ExtremeEventType AS t
    ON e.event_type_id = t.event_type_id;
GO


SELECT
    COUNT_BIG(*) AS RemainingDuplicateGroups

FROM
(
    SELECT
        observation_id,
        event_type_id

    FROM silver.ExtremeWeatherEvent

    GROUP BY
        observation_id,
        event_type_id

    HAVING COUNT_BIG(*) > 1

) AS DuplicateGroups;
GO


SELECT
    COUNT_BIG(*) AS SourceEvents,

    COUNT_BIG(CASE
        WHEN e.event_id IS NOT NULL
        THEN 1 END) AS RetainedEvents,

    COUNT_BIG(CASE
        WHEN r.source_record_id IS NOT NULL
        THEN 1 END) AS RejectedEvents,

    COUNT_BIG(CASE
        WHEN s.IsDuplicate = 1
        THEN 1 END) AS DuplicateEvents,

    COUNT_BIG(CASE
        WHEN
            CASE WHEN e.event_id IS NOT NULL
                THEN 1 ELSE 0 END
          + CASE WHEN r.source_record_id IS NOT NULL
                THEN 1 ELSE 0 END
          + CASE WHEN s.IsDuplicate = 1
                THEN 1 ELSE 0 END
            <> 1
        THEN 1 END) AS PartitionErrors

FROM staging.ExtremeWeatherEvent AS s

LEFT JOIN silver.ExtremeWeatherEvent AS e
    ON s.event_id = e.event_id

LEFT JOIN silver.RejectedRecords AS r
    ON s.event_id = r.source_record_id
   AND r.source_table = 'ExtremeWeatherEvent';
GO


SELECT
    issue_type,
    action_taken,
    COUNT_BIG(*) AS AuditRecords

FROM silver.DataQualityAudit

WHERE source_table = 'ExtremeWeatherEvent'

GROUP BY
    issue_type,
    action_taken

ORDER BY issue_type;
GO


SELECT
    t.event_type_name,
    e.severity_level,
    COUNT_BIG(*) AS TotalEvents

FROM silver.ExtremeWeatherEvent AS e

INNER JOIN silver.ExtremeEventType AS t
    ON e.event_type_id = t.event_type_id

GROUP BY
    t.event_type_name,
    e.severity_level

ORDER BY
    t.event_type_name,
    e.severity_level;
GO

