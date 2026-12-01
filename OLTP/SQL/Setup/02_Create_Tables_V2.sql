USE AfghanistanWeatherOLTP;
GO

-- 1. Province
CREATE TABLE dbo.Province (
    province_id INT IDENTITY(1,1) PRIMARY KEY,
    province_name NVARCHAR(100) NOT NULL
);
GO

-- 2. District
CREATE TABLE dbo.District (
    district_id INT IDENTITY(1,1) PRIMARY KEY,
    district_name NVARCHAR(100) NOT NULL,
    province_id INT NOT NULL
);
GO

-- 3. WeatherStation
CREATE TABLE dbo.WeatherStation (
    station_id INT IDENTITY(1,1) PRIMARY KEY,
    station_name NVARCHAR(150) NOT NULL,
    district_id INT NOT NULL,
    latitude VARCHAR(50) NULL,
    longitude VARCHAR(50) NULL,
    elevation VARCHAR(50) NULL
);
GO

-- 4. WeatherCondition
CREATE TABLE dbo.WeatherCondition (
    condition_id INT IDENTITY(1,1) PRIMARY KEY,
    condition_name NVARCHAR(50) NOT NULL,
    description NVARCHAR(255) NULL
);
GO

-- 5. WeatherObservation
CREATE TABLE dbo.WeatherObservation (
    observation_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    station_id INT NOT NULL,
    observation_datetime VARCHAR(50) NULL,
    temperature VARCHAR(50) NULL,
    humidity VARCHAR(50) NULL,
    rainfall VARCHAR(50) NULL,
    wind_speed VARCHAR(50) NULL,
    atmospheric_pressure VARCHAR(50) NULL,
    condition_id INT NOT NULL,
    temperature_unit VARCHAR(10) NULL
);
GO

-- 6. ExtremeEventType
CREATE TABLE dbo.ExtremeEventType (
    event_type_id INT IDENTITY(1,1) PRIMARY KEY,
    event_type_name NVARCHAR(100) NOT NULL,
    description NVARCHAR(255) NULL
);
GO

-- 7. ExtremeWeatherEvent
CREATE TABLE dbo.ExtremeWeatherEvent (
    event_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    observation_id BIGINT NOT NULL,
    event_type_id INT NOT NULL,
    severity_level NVARCHAR(20) NULL,
    description NVARCHAR(255) NULL
);
GO