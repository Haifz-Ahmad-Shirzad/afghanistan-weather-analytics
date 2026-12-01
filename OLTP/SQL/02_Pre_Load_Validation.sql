USE AfghanistanWeatherOLTP;
GO

SELECT 'Province' AS TableName,
       COUNT(*) AS RecordCount
FROM dbo.Province

UNION ALL

SELECT 'District', COUNT(*)
FROM dbo.District

UNION ALL

SELECT 'WeatherStation', COUNT(*)
FROM dbo.WeatherStation

UNION ALL

SELECT 'WeatherCondition', COUNT(*)
FROM dbo.WeatherCondition

UNION ALL

SELECT 'WeatherObservation', COUNT(*)
FROM dbo.WeatherObservation

UNION ALL

SELECT 'ExtremeEventType', COUNT(*)
FROM dbo.ExtremeEventType

UNION ALL

SELECT 'ExtremeWeatherEvent', COUNT(*)
FROM dbo.ExtremeWeatherEvent;