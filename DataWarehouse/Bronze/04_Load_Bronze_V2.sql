USE AfghanistanWeatherDW;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Prevent accidental duplicate loading

    IF EXISTS (SELECT 1 FROM bronze.Province)
    OR EXISTS (SELECT 1 FROM bronze.District)
    OR EXISTS (SELECT 1 FROM bronze.WeatherStation)
    OR EXISTS (SELECT 1 FROM bronze.WeatherCondition)
    OR EXISTS (SELECT 1 FROM bronze.WeatherObservation)
    OR EXISTS (SELECT 1 FROM bronze.ExtremeEventType)
    OR EXISTS (SELECT 1 FROM bronze.ExtremeWeatherEvent)
    BEGIN
        THROW 50001, 'Bronze tables are not empty.', 1;
    END;


    -- 1. Load Province

    INSERT INTO bronze.Province
    (
        province_id,
        province_name
    )
    SELECT
        province_id,
        province_name
    FROM AfghanistanWeatherOLTP.dbo.Province;

    PRINT 'Province loaded successfully.';


    -- 2. Load District

    INSERT INTO bronze.District
    (
        district_id,
        district_name,
        province_id
    )
    SELECT
        district_id,
        district_name,
        province_id
    FROM AfghanistanWeatherOLTP.dbo.District;

    PRINT 'District loaded successfully.';


    -- 3. Load WeatherStation

    INSERT INTO bronze.WeatherStation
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
        station_name,
        district_id,
        latitude,
        longitude,
        elevation
    FROM AfghanistanWeatherOLTP.dbo.WeatherStation;

    PRINT 'WeatherStation loaded successfully.';


    -- 4. Load WeatherCondition

    INSERT INTO bronze.WeatherCondition
    (
        condition_id,
        condition_name,
        description
    )
    SELECT
        condition_id,
        condition_name,
        description
    FROM AfghanistanWeatherOLTP.dbo.WeatherCondition;

    PRINT 'WeatherCondition loaded successfully.';


    -- 5. Load ExtremeEventType

    INSERT INTO bronze.ExtremeEventType
    (
        event_type_id,
        event_type_name,
        description
    )
    SELECT
        event_type_id,
        event_type_name,
        description
    FROM AfghanistanWeatherOLTP.dbo.ExtremeEventType;

    PRINT 'ExtremeEventType loaded successfully.';


    -- 6. Load WeatherObservation

    INSERT INTO bronze.WeatherObservation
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
    FROM AfghanistanWeatherOLTP.dbo.WeatherObservation;

    PRINT 'WeatherObservation loaded successfully.';


    -- 7. Load ExtremeWeatherEvent

    INSERT INTO bronze.ExtremeWeatherEvent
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
    FROM AfghanistanWeatherOLTP.dbo.ExtremeWeatherEvent;

    PRINT 'ExtremeWeatherEvent loaded successfully.';


    -- Commit all seven tables

    COMMIT TRANSACTION;

    PRINT 'Bronze V2 data ingestion completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    PRINT 'Bronze loading failed. Transaction rolled back.';

    THROW;

END CATCH;