USE AfghanistanWeatherDW;
GO

IF OBJECT_ID('staging.ExtremeWeatherEvent', 'U') IS NULL
BEGIN

    CREATE TABLE staging.ExtremeWeatherEvent
    (
        event_id BIGINT NOT NULL PRIMARY KEY,

        original_observation_id BIGINT NULL,
        observation_id BIGINT NULL,
        event_type_id INT NULL,

        original_severity NVARCHAR(20) NULL,
        normalized_severity NVARCHAR(20) NULL,
        severity_level NVARCHAR(20) NULL,

        original_description NVARCHAR(255) NULL,
        description NVARCHAR(255) NULL,

        supporting_measurement DECIMAL(18,2) NULL,

        IsRemapped BIT NOT NULL DEFAULT 0,
        InvalidObservation BIT NOT NULL DEFAULT 0,
        InvalidEventType BIT NOT NULL DEFAULT 0,
        InvalidClassification BIT NOT NULL DEFAULT 0,
        MissingMeasurement BIT NOT NULL DEFAULT 0,

        IsRejected BIT NOT NULL DEFAULT 0,
        IsDuplicate BIT NOT NULL DEFAULT 0,

        CanonicalEventID BIGINT NULL,
        RejectionReason NVARCHAR(500) NULL
    );

END;
GO



SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF EXISTS (
        SELECT 1
        FROM staging.ExtremeWeatherEvent
    )
        THROW 50001, 'Event staging is not empty.', 1;

    ;WITH Resolved AS
    (
        SELECT
            b.event_id,

            b.observation_id
                AS OriginalObservationID,

            o.observation_id
                AS ResolvedObservationID,

            e.event_type_id AS ValidEventTypeID,
            e.event_type_name,

            b.severity_level AS OriginalSeverity,
            b.description AS OriginalDescription,

            CASE UPPER(TRIM(b.severity_level))
                WHEN 'LOW' THEN 'Low'
                WHEN 'MODERATE' THEN 'Moderate'
                WHEN 'MEDIUM' THEN 'Moderate'
                WHEN 'HIGH' THEN 'High'
                WHEN 'SEVERE' THEN 'High'
                WHEN 'CRITICAL' THEN 'Critical'
                WHEN 'EXTREME' THEN 'Critical'
                ELSE NULL
            END AS NormalizedSeverity,

            CASE e.event_type_name
                WHEN 'Extreme Heat'
                    THEN o.temperature
                WHEN 'Extreme Cold'
                    THEN o.temperature
                WHEN 'Heavy Rainfall'
                    THEN o.rainfall
                WHEN 'Strong Wind'
                    THEN o.wind_speed
            END AS SupportingMeasurement,

            CASE
                WHEN m.canonical_observation_id IS NOT NULL
                THEN 1 ELSE 0
            END AS Remapped

        FROM bronze.ExtremeWeatherEvent AS b

        LEFT JOIN silver.ObservationDuplicateMap AS m
            ON b.observation_id =
               m.duplicate_observation_id

        LEFT JOIN silver.WeatherObservation AS o
            ON o.observation_id =
               COALESCE(
                   m.canonical_observation_id,
                   b.observation_id
               )

        LEFT JOIN silver.ExtremeEventType AS e
            ON b.event_type_id = e.event_type_id
    ),

    Classified AS
    (
        SELECT *,

            CASE
                WHEN ResolvedObservationID IS NULL
                THEN 1 ELSE 0
            END AS ObservationError,

            CASE
                WHEN ValidEventTypeID IS NULL
                THEN 1 ELSE 0
            END AS EventTypeError,

            CASE
                WHEN ResolvedObservationID IS NOT NULL
                 AND ValidEventTypeID IS NOT NULL
                 AND SupportingMeasurement IS NULL
                THEN 1 ELSE 0
            END AS MeasurementError,

            CASE
                WHEN event_type_name = 'Extreme Heat'
                 AND SupportingMeasurement < 45
                    THEN 1

                WHEN event_type_name = 'Extreme Cold'
                 AND SupportingMeasurement > -25
                    THEN 1

                WHEN event_type_name = 'Heavy Rainfall'
                 AND SupportingMeasurement < 15
                    THEN 1

                WHEN event_type_name = 'Strong Wind'
                 AND SupportingMeasurement < 50
                    THEN 1

                ELSE 0
            END AS ClassificationError

        FROM Resolved
    ),

    SeverityCalculated AS
    (
        SELECT *,

            CASE

                WHEN ObservationError = 1
                  OR EventTypeError = 1
                  OR MeasurementError = 1
                  OR ClassificationError = 1
                    THEN NULL

                WHEN event_type_name = 'Extreme Heat'
                THEN
                    CASE
                        WHEN SupportingMeasurement >= 50
                            THEN 'Critical'
                        WHEN SupportingMeasurement > 47
                            THEN 'High'
                        ELSE 'Moderate'
                    END

                WHEN event_type_name = 'Extreme Cold'
                THEN
                    CASE
                        WHEN SupportingMeasurement <= -32
                            THEN 'Critical'
                        WHEN SupportingMeasurement < -28
                            THEN 'High'
                        ELSE 'Moderate'
                    END

                WHEN event_type_name = 'Heavy Rainfall'
                THEN
                    CASE
                        WHEN SupportingMeasurement >= 19
                            THEN 'Critical'
                        WHEN SupportingMeasurement >= 17
                            THEN 'High'
                        ELSE 'Moderate'
                    END

                WHEN event_type_name = 'Strong Wind'
                THEN
                    CASE
                        WHEN SupportingMeasurement >= 58
                            THEN 'Critical'
                        WHEN SupportingMeasurement >= 54
                            THEN 'High'
                        ELSE 'Moderate'
                    END

            END AS CalculatedSeverity

        FROM Classified
    )

    INSERT INTO staging.ExtremeWeatherEvent
    (
        event_id,
        original_observation_id,
        observation_id,
        event_type_id,
        original_severity,
        normalized_severity,
        severity_level,
        original_description,
        description,
        supporting_measurement,
        IsRemapped,
        InvalidObservation,
        InvalidEventType,
        InvalidClassification,
        MissingMeasurement,
        IsRejected,
        RejectionReason
    )

    SELECT
        event_id,
        OriginalObservationID,
        ResolvedObservationID,
        ValidEventTypeID,
        OriginalSeverity,
        NormalizedSeverity,
        CalculatedSeverity,
        OriginalDescription,

        CASE
            WHEN CalculatedSeverity IS NOT NULL
            THEN CONCAT(
                event_type_name,
                ' detected. Severity: ',
                CalculatedSeverity
            )
            ELSE NULL
        END,

        SupportingMeasurement,
        Remapped,
        ObservationError,
        EventTypeError,
        ClassificationError,
        MeasurementError,

        CASE
            WHEN ObservationError = 1
              OR EventTypeError = 1
              OR ClassificationError = 1
              OR MeasurementError = 1
            THEN 1 ELSE 0
        END,

        NULLIF(
            CONCAT_WS(
                '; ',

                CASE WHEN ObservationError = 1
                    THEN 'InvalidObservationID' END,

                CASE WHEN EventTypeError = 1
                    THEN 'InvalidEventTypeID' END,

                CASE WHEN ClassificationError = 1
                    THEN 'IncorrectClassification' END,

                CASE WHEN MeasurementError = 1
                    THEN 'MissingSupportingMeasurement' END
            ),
            ''
        )

    FROM SeverityCalculated;

    IF (
        SELECT COUNT_BIG(*)
        FROM staging.ExtremeWeatherEvent
    ) <> 925189
        THROW 50002, 'Event staging count mismatch.', 1;

    COMMIT TRANSACTION;

    PRINT '925,189 extreme weather events staged.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


SELECT
    COUNT_BIG(*) AS TotalStagedEvents,

    COUNT_BIG(CASE
        WHEN IsRemapped = 1
        THEN 1 END) AS RemappedObservations,

    COUNT_BIG(CASE
        WHEN InvalidObservation = 1
        THEN 1 END) AS InvalidObservations,

    COUNT_BIG(CASE
        WHEN InvalidEventType = 1
        THEN 1 END) AS InvalidEventTypes,

    COUNT_BIG(CASE
        WHEN InvalidClassification = 1
        THEN 1 END) AS InvalidClassifications,

    COUNT_BIG(CASE
        WHEN MissingMeasurement = 1
        THEN 1 END) AS MissingMeasurements,

    COUNT_BIG(CASE
        WHEN IsRejected = 1
        THEN 1 END) AS RejectedEvents,

    COUNT_BIG(CASE
        WHEN IsRejected = 0
        THEN 1 END) AS EligibleEvents

FROM staging.ExtremeWeatherEvent;
GO


SELECT
    RejectionReason,
    COUNT_BIG(*) AS RejectedEvents

FROM staging.ExtremeWeatherEvent

WHERE IsRejected = 1

GROUP BY RejectionReason

ORDER BY RejectedEvents DESC;
GO


SELECT
    severity_level,
    COUNT_BIG(*) AS TotalEvents

FROM staging.ExtremeWeatherEvent

WHERE IsRejected = 0

GROUP BY severity_level;
GO

