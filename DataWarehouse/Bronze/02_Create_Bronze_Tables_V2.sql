-- =============================================
-- Afghanistan Weather Data Warehouse
-- Bronze Layer V2: Physical Table Creation
-- =============================================

USE AfghanistanWeatherDW;
GO

-- 1. Province

CREATE TABLE bronze.Province
(
    province_id INT NULL,
    province_name NVARCHAR(100) NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 2. District

CREATE TABLE bronze.District
(
    district_id INT NULL,
    district_name NVARCHAR(100) NULL,
    province_id INT NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 3. WeatherStation

CREATE TABLE bronze.WeatherStation
(
    station_id INT NULL,
    station_name NVARCHAR(150) NULL,
    district_id INT NULL,
    latitude VARCHAR(50) NULL,
    longitude VARCHAR(50) NULL,
    elevation VARCHAR(50) NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 4. WeatherCondition

CREATE TABLE bronze.WeatherCondition
(
    condition_id INT NULL,
    condition_name NVARCHAR(50) NULL,
    description NVARCHAR(255) NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 5. ExtremeEventType

CREATE TABLE bronze.ExtremeEventType
(
    event_type_id INT NULL,
    event_type_name NVARCHAR(100) NULL,
    description NVARCHAR(255) NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 6. WeatherObservation

CREATE TABLE bronze.WeatherObservation
(
    observation_id BIGINT NULL,
    station_id INT NULL,
    observation_datetime VARCHAR(50) NULL,
    temperature VARCHAR(50) NULL,
    humidity VARCHAR(50) NULL,
    rainfall VARCHAR(50) NULL,
    wind_speed VARCHAR(50) NULL,
    atmospheric_pressure VARCHAR(50) NULL,
    condition_id INT NULL,
    temperature_unit VARCHAR(10) NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 7. ExtremeWeatherEvent

CREATE TABLE bronze.ExtremeWeatherEvent
(
    event_id BIGINT NULL,
    observation_id BIGINT NULL,
    event_type_id INT NULL,
    severity_level NVARCHAR(20) NULL,
    description NVARCHAR(255) NULL,

    BronzeLoadDatetime DATETIME2(0)
        NOT NULL DEFAULT SYSDATETIME()
);
GO