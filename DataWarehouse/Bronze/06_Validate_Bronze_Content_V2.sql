USE AfghanistanWeatherDW;
GO

SELECT
    province_id,
    CAST(province_name AS VARBINARY(200))
FROM AfghanistanWeatherOLTP.dbo.Province

EXCEPT

SELECT
    province_id,
    CAST(province_name AS VARBINARY(200))
FROM bronze.Province;


SELECT
    district_id,
    CAST(district_name AS VARBINARY(200)),
    province_id
FROM AfghanistanWeatherOLTP.dbo.District

EXCEPT

SELECT
    district_id,
    CAST(district_name AS VARBINARY(200)),
    province_id
FROM bronze.District;



SELECT
    station_id,
    CAST(station_name AS VARBINARY(300)),
    district_id,
    CAST(latitude AS VARBINARY(50)),
    CAST(longitude AS VARBINARY(50)),
    CAST(elevation AS VARBINARY(50))
FROM AfghanistanWeatherOLTP.dbo.WeatherStation

EXCEPT

SELECT
    station_id,
    CAST(station_name AS VARBINARY(300)),
    district_id,
    CAST(latitude AS VARBINARY(50)),
    CAST(longitude AS VARBINARY(50)),
    CAST(elevation AS VARBINARY(50))
FROM bronze.WeatherStation;



SELECT
    condition_id,
    CAST(condition_name AS VARBINARY(100)),
    CAST(description AS VARBINARY(510))
FROM AfghanistanWeatherOLTP.dbo.WeatherCondition

EXCEPT

SELECT
    condition_id,
    CAST(condition_name AS VARBINARY(100)),
    CAST(description AS VARBINARY(510))
FROM bronze.WeatherCondition;



SELECT
    event_type_id,
    CAST(event_type_name AS VARBINARY(200)),
    CAST(description AS VARBINARY(510))
FROM AfghanistanWeatherOLTP.dbo.ExtremeEventType

EXCEPT

SELECT
    event_type_id,
    CAST(event_type_name AS VARBINARY(200)),
    CAST(description AS VARBINARY(510))
FROM bronze.ExtremeEventType;



SELECT
    observation_id,
    station_id,
    CAST(observation_datetime AS VARBINARY(50)),
    CAST(temperature AS VARBINARY(50)),
    CAST(humidity AS VARBINARY(50)),
    CAST(rainfall AS VARBINARY(50)),
    CAST(wind_speed AS VARBINARY(50)),
    CAST(atmospheric_pressure AS VARBINARY(50)),
    condition_id,
    CAST(temperature_unit AS VARBINARY(10))
FROM AfghanistanWeatherOLTP.dbo.WeatherObservation

EXCEPT

SELECT
    observation_id,
    station_id,
    CAST(observation_datetime AS VARBINARY(50)),
    CAST(temperature AS VARBINARY(50)),
    CAST(humidity AS VARBINARY(50)),
    CAST(rainfall AS VARBINARY(50)),
    CAST(wind_speed AS VARBINARY(50)),
    CAST(atmospheric_pressure AS VARBINARY(50)),
    condition_id,
    CAST(temperature_unit AS VARBINARY(10))
FROM bronze.WeatherObservation;



SELECT
    event_id,
    observation_id,
    event_type_id,
    CAST(severity_level AS VARBINARY(40)),
    CAST(description AS VARBINARY(510))
FROM AfghanistanWeatherOLTP.dbo.ExtremeWeatherEvent

EXCEPT

SELECT
    event_id,
    observation_id,
    event_type_id,
    CAST(severity_level AS VARBINARY(40)),
    CAST(description AS VARBINARY(510))
FROM bronze.ExtremeWeatherEvent;