USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF OBJECT_ID('staging.RejectedObservations', 'U') IS NULL
    BEGIN

        CREATE TABLE staging.RejectedObservations
        (
            source_record_id BIGINT NOT NULL PRIMARY KEY,
            rejection_reason NVARCHAR(500) NOT NULL
        );

    END;

    IF EXISTS (SELECT 1 FROM staging.RejectedObservations)
        THROW 50001, 'Quarantine staging is not empty.', 1;

    INSERT INTO staging.RejectedObservations
    (
        source_record_id,
        rejection_reason
    )
    SELECT
        observation_id,

        CASE
            WHEN InvalidTimestamp = 1
             AND InvalidStation = 1
                THEN 'InvalidTimestamp; InvalidStationID'

            WHEN InvalidTimestamp = 1
                THEN 'InvalidTimestamp'

            WHEN InvalidStation = 1
                THEN 'InvalidStationID'
        END

    FROM staging.WeatherObservation

    WHERE IsRejected = 1;

    IF (
        SELECT COUNT_BIG(*)
        FROM staging.RejectedObservations
    ) <> 3295
        THROW 50002, 'Unexpected quarantine count.', 1;

    COMMIT TRANSACTION;

    PRINT '3,295 quarantine records prepared.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


SELECT
    rejection_reason,
    COUNT_BIG(*) AS RejectedRecords
FROM staging.RejectedObservations
GROUP BY rejection_reason;
GO





SELECT
    COUNT_BIG(*) AS DuplicateMappings,

    COUNT_BIG(CASE
        WHEN d.observation_id IS NULL
          OR c.observation_id IS NULL
          OR d.IsRejected = 1
          OR c.IsRejected = 1
          OR d.station_id <> c.station_id
          OR d.observation_datetime
             <> c.observation_datetime
          OR c.observation_id >= d.observation_id
        THEN 1 END) AS InvalidMappings,

    COUNT_BIG(CASE
        WHEN d.temperature IS DISTINCT FROM c.temperature
          OR d.humidity IS DISTINCT FROM c.humidity
          OR d.rainfall IS DISTINCT FROM c.rainfall
          OR d.wind_speed IS DISTINCT FROM c.wind_speed
          OR d.atmospheric_pressure
             IS DISTINCT FROM c.atmospheric_pressure
          OR d.condition_id IS DISTINCT FROM c.condition_id
          OR d.temperature_unit
             IS DISTINCT FROM c.temperature_unit
        THEN 1 END) AS ContentMismatches

FROM staging.ObservationDuplicateMap AS m

LEFT JOIN staging.WeatherObservation AS d
    ON m.duplicate_observation_id = d.observation_id

LEFT JOIN staging.WeatherObservation AS c
    ON m.canonical_observation_id = c.observation_id;
GO