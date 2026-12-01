USE AfghanistanWeatherDW;
GO

IF OBJECT_ID('staging.ObservationAudit', 'U') IS NULL
BEGIN

    CREATE TABLE staging.ObservationAudit
    (
        source_table NVARCHAR(128) NOT NULL,
        source_record_id BIGINT NOT NULL,
        column_name NVARCHAR(128) NOT NULL,
        issue_type NVARCHAR(100) NOT NULL,
        original_value NVARCHAR(500) NULL,
        cleaned_value NVARCHAR(500) NULL,
        action_taken NVARCHAR(50) NOT NULL,

        PRIMARY KEY CLUSTERED
        (
            source_record_id,
            column_name,
            issue_type
        )
    );

END;
GO


SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF EXISTS (SELECT 1 FROM staging.ObservationAudit)
        THROW 50001, 'Audit staging is not empty.', 1;

    INSERT INTO staging.ObservationAudit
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
        'WeatherObservation',
        b.observation_id,
        v.ColumnName,

        CASE
            WHEN NULLIF(TRIM(v.RawValue), '') IS NULL
                THEN 'MissingMeasurement'

            WHEN TRY_CONVERT(
                DECIMAL(18,6), TRIM(v.RawValue)
            ) IS NULL
                THEN 'InvalidNumeric'

            ELSE 'InvalidRange'
        END,

        v.RawValue,
        NULL,

        CASE
            WHEN NULLIF(TRIM(v.RawValue), '') IS NULL
                THEN 'PreservedNULL'
            ELSE 'ConvertedToNULL'
        END

    FROM bronze.WeatherObservation AS b

    INNER JOIN staging.WeatherObservation AS s
        ON b.observation_id = s.observation_id

    CROSS APPLY
    (
        VALUES
        ('temperature', b.temperature, s.temperature),
        ('humidity', b.humidity, s.humidity),
        ('rainfall', b.rainfall, s.rainfall),
        ('wind_speed', b.wind_speed, s.wind_speed),
        ('atmospheric_pressure',
            b.atmospheric_pressure,
            s.atmospheric_pressure)
    ) AS v(ColumnName, RawValue, CleanedValue)

    WHERE v.CleanedValue IS NULL

    OPTION (RECOMPILE);

    IF (
        SELECT COUNT_BIG(*)
        FROM staging.ObservationAudit
    ) <> 24105
        THROW 50002, 'Unexpected measurement audit count.', 1;

    COMMIT TRANSACTION;

    PRINT '24,105 measurement audit records rebuilt.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


