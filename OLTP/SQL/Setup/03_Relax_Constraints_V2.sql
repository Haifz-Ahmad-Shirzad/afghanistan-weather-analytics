USE AfghanistanWeatherOLTP;
GO

-- Allow missing station references
ALTER TABLE dbo.WeatherObservation
ALTER COLUMN station_id INT NULL;

-- Allow missing weather conditions
ALTER TABLE dbo.WeatherObservation
ALTER COLUMN condition_id INT NULL;

-- Allow missing district references
ALTER TABLE dbo.WeatherStation
ALTER COLUMN district_id INT NULL;

-- Allow missing station names
ALTER TABLE dbo.WeatherStation
ALTER COLUMN station_name NVARCHAR(150) NULL;

-- Allow missing observation references
ALTER TABLE dbo.ExtremeWeatherEvent
ALTER COLUMN observation_id BIGINT NULL;

-- Allow missing event type references
ALTER TABLE dbo.ExtremeWeatherEvent
ALTER COLUMN event_type_id INT NULL;
GO