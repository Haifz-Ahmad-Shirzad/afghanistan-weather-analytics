/*
=====================================================
Project: Afghanistan Weather Data Warehouse
Layer: Silver
Script: 02_Create_Silver_Tables.sql
Purpose: Create Silver business tables
Execution: Fresh warehouse setup only
=====================================================
*/

USE AfghanistanWeatherDW;
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Create Silver schema if it does not exist
    IF SCHEMA_ID('silver') IS NULL
        EXEC('CREATE SCHEMA silver');

    -- Prevent accidental recreation
    IF EXISTS (
        SELECT 1
        FROM sys.tables
        WHERE schema_id = SCHEMA_ID('silver')
          AND name IN (
              'Province', 'District', 'WeatherStation',
              'WeatherCondition', 'ExtremeEventType',
              'WeatherObservation', 'ExtremeWeatherEvent'
          )
    )
        THROW 50001, 'Silver business tables already exist.', 1;

    -- 1. Province
    CREATE TABLE silver.Province
    (
        province_id INT NOT NULL,
        province_name NVARCHAR(100) NOT NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_Province
            PRIMARY KEY (province_id),

        CONSTRAINT UQ_Silver_Province_Name
            UNIQUE (province_name)
    );

    -- 2. District
    CREATE TABLE silver.District
    (
        district_id INT NOT NULL,
        district_name NVARCHAR(100) NOT NULL,
        province_id INT NOT NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_District
            PRIMARY KEY (district_id),

        CONSTRAINT UQ_Silver_District_Province_Name
            UNIQUE (province_id, district_name),

        CONSTRAINT FK_Silver_District_Province
            FOREIGN KEY (province_id)
            REFERENCES silver.Province(province_id)
    );

    -- 3. WeatherStation
    CREATE TABLE silver.WeatherStation
    (
        station_id INT NOT NULL,
        station_name NVARCHAR(150) NOT NULL,
        district_id INT NOT NULL,
        latitude DECIMAL(9,6) NULL,
        longitude DECIMAL(9,6) NULL,
        elevation DECIMAL(8,2) NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_WeatherStation
            PRIMARY KEY (station_id),

        CONSTRAINT FK_Silver_Station_District
            FOREIGN KEY (district_id)
            REFERENCES silver.District(district_id),

        CONSTRAINT CK_Silver_Station_Latitude
            CHECK (latitude BETWEEN -90 AND 90),

        CONSTRAINT CK_Silver_Station_Longitude
            CHECK (longitude BETWEEN -180 AND 180)
    );

    -- 4. WeatherCondition
    CREATE TABLE silver.WeatherCondition
    (
        condition_id INT NOT NULL,
        condition_name NVARCHAR(50) NOT NULL,
        description NVARCHAR(255) NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_WeatherCondition
            PRIMARY KEY (condition_id),

        CONSTRAINT UQ_Silver_Condition_Name
            UNIQUE (condition_name)
    );

    -- 5. ExtremeEventType
    CREATE TABLE silver.ExtremeEventType
    (
        event_type_id INT NOT NULL,
        event_type_name NVARCHAR(100) NOT NULL,
        description NVARCHAR(255) NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_ExtremeEventType
            PRIMARY KEY (event_type_id),

        CONSTRAINT UQ_Silver_EventType_Name
            UNIQUE (event_type_name)
    );

    -- 6. WeatherObservation
    CREATE TABLE silver.WeatherObservation
    (
        observation_id BIGINT NOT NULL,
        station_id INT NOT NULL,
        observation_datetime DATETIME2(0) NOT NULL,

        temperature DECIMAL(5,2) NULL,
        humidity DECIMAL(5,2) NULL,
        rainfall DECIMAL(8,2) NULL,
        wind_speed DECIMAL(6,2) NULL,
        atmospheric_pressure DECIMAL(7,2) NULL,

        condition_id INT NULL,
        temperature_unit CHAR(1) NOT NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_WeatherObservation
            PRIMARY KEY (observation_id),

        CONSTRAINT UQ_Silver_Observation_Grain
            UNIQUE (station_id, observation_datetime),

        CONSTRAINT FK_Silver_Observation_Station
            FOREIGN KEY (station_id)
            REFERENCES silver.WeatherStation(station_id),

        CONSTRAINT FK_Silver_Observation_Condition
            FOREIGN KEY (condition_id)
            REFERENCES silver.WeatherCondition(condition_id),

        CONSTRAINT CK_Silver_Observation_Temperature
            CHECK (temperature BETWEEN -40 AND 55),

        CONSTRAINT CK_Silver_Observation_Humidity
            CHECK (humidity BETWEEN 0 AND 100),

        CONSTRAINT CK_Silver_Observation_Rainfall
            CHECK (rainfall >= 0),

        CONSTRAINT CK_Silver_Observation_WindSpeed
            CHECK (wind_speed >= 0),

        CONSTRAINT CK_Silver_Observation_Pressure
            CHECK (atmospheric_pressure > 0),

        CONSTRAINT CK_Silver_Observation_Unit
            CHECK (temperature_unit = 'C'),

        CONSTRAINT CK_Silver_Observation_Period
            CHECK (
                observation_datetime >= '20210101'
                AND observation_datetime < '20260101'
            ),

        CONSTRAINT CK_Silver_Observation_Hour
            CHECK (
                DATEPART(MINUTE, observation_datetime) = 0
                AND DATEPART(SECOND, observation_datetime) = 0
            )
    );

    -- 7. ExtremeWeatherEvent
    CREATE TABLE silver.ExtremeWeatherEvent
    (
        event_id BIGINT NOT NULL,
        observation_id BIGINT NOT NULL,
        event_type_id INT NOT NULL,
        severity_level NVARCHAR(20) NOT NULL,
        description NVARCHAR(255) NOT NULL,

        SilverLoadDatetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_ExtremeWeatherEvent
            PRIMARY KEY (event_id),

        CONSTRAINT UQ_Silver_Event_Grain
            UNIQUE (observation_id, event_type_id),

        CONSTRAINT FK_Silver_Event_Observation
            FOREIGN KEY (observation_id)
            REFERENCES silver.WeatherObservation(observation_id),

        CONSTRAINT FK_Silver_Event_Type
            FOREIGN KEY (event_type_id)
            REFERENCES silver.ExtremeEventType(event_type_id),

        CONSTRAINT CK_Silver_Event_Severity
            CHECK (
                severity_level IN (
                    'Low', 'Moderate', 'High', 'Critical'
                )
            )
    );

    COMMIT TRANSACTION;

    PRINT 'Silver business tables created successfully.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO