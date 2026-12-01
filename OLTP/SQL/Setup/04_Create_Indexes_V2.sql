USE AfghanistanWeatherOLTP;
GO

-- 1. District by province
CREATE NONCLUSTERED INDEX IX_District_Province
ON dbo.District (province_id);
GO

-- 2. Weather station by district
CREATE NONCLUSTERED INDEX IX_Station_District
ON dbo.WeatherStation (district_id);
GO

-- 3. Weather observation by station and datetime
CREATE NONCLUSTERED INDEX IX_Observation_Station_DateTime
ON dbo.WeatherObservation (
    station_id,
    observation_datetime
);
GO

-- 4. Weather observation by condition
CREATE NONCLUSTERED INDEX IX_Observation_Condition
ON dbo.WeatherObservation (condition_id);
GO

-- 5. Extreme event by observation
CREATE NONCLUSTERED INDEX IX_Event_Observation
ON dbo.ExtremeWeatherEvent (observation_id);
GO

-- 6. Extreme event by type
CREATE NONCLUSTERED INDEX IX_Event_Type
ON dbo.ExtremeWeatherEvent (event_type_id);
GO



USE AfghanistanWeatherOLTP;
GO

SELECT
    OBJECT_NAME(object_id) AS TableName,
    name AS IndexName,
    type_desc AS IndexType,
    is_unique AS IsUnique
FROM sys.indexes
WHERE type = 2
  AND is_primary_key = 0
  AND OBJECTPROPERTY(object_id, 'IsUserTable') = 1
ORDER BY TableName, IndexName;