USE AfghanistanWeatherDW;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- 1. Verify incoming foreign key dependencies

    IF EXISTS
    (
        SELECT 1
        FROM sys.foreign_keys
        WHERE OBJECT_SCHEMA_NAME(referenced_object_id) = 'bronze'
    )
    BEGIN
        THROW 50001, 'Bronze foreign key dependencies exist.', 1;
    END;


    -- 2. Remove Bronze V1 records

    TRUNCATE TABLE bronze.ExtremeWeatherEvent;
    TRUNCATE TABLE bronze.WeatherObservation;
    TRUNCATE TABLE bronze.WeatherStation;
    TRUNCATE TABLE bronze.WeatherCondition;
    TRUNCATE TABLE bronze.ExtremeEventType;
    TRUNCATE TABLE bronze.District;
    TRUNCATE TABLE bronze.Province;

    PRINT 'Bronze V1 records removed.';


    -- 3. Modify WeatherStation columns

    ALTER TABLE bronze.WeatherStation
    ALTER COLUMN latitude VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherStation
    ALTER COLUMN longitude VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherStation
    ALTER COLUMN elevation VARCHAR(50) NULL;

    PRINT 'WeatherStation structure modified.';


    -- 4. Modify WeatherObservation columns

    ALTER TABLE bronze.WeatherObservation
    ALTER COLUMN observation_datetime VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherObservation
    ALTER COLUMN temperature VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherObservation
    ALTER COLUMN humidity VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherObservation
    ALTER COLUMN rainfall VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherObservation
    ALTER COLUMN wind_speed VARCHAR(50) NULL;

    ALTER TABLE bronze.WeatherObservation
    ALTER COLUMN atmospheric_pressure VARCHAR(50) NULL;


    -- 5. Add temperature unit column

    ALTER TABLE bronze.WeatherObservation
    ADD temperature_unit VARCHAR(10) NULL;

    PRINT 'WeatherObservation structure modified.';


    -- 6. Verify total Bronze columns

    IF
    (
        SELECT COUNT(*)
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'bronze'
    ) <> 39
    BEGIN
        THROW 50002, 'Unexpected Bronze column count.', 1;
    END;


    -- 7. Commit changes

    COMMIT TRANSACTION;

    PRINT 'Bronze V2 structure modification completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    PRINT 'Migration failed. Transaction rolled back.';

    THROW;

END CATCH;