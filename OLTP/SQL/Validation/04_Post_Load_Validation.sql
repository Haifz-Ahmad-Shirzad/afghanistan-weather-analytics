USE AfghanistanWeatherOLTP;
GO

DBCC CHECKDB ('AfghanistanWeatherOLTP')
WITH NO_INFOMSGS, ALL_ERRORMSGS;


SELECT 'Province' AS TableName,
       COUNT_BIG(*) AS RecordCount
FROM dbo.Province

UNION ALL

SELECT 'District', COUNT_BIG(*)
FROM dbo.District

UNION ALL

SELECT 'WeatherStation', COUNT_BIG(*)
FROM dbo.WeatherStation

UNION ALL

SELECT 'WeatherCondition', COUNT_BIG(*)
FROM dbo.WeatherCondition

UNION ALL

SELECT 'WeatherObservation', COUNT_BIG(*)
FROM dbo.WeatherObservation

UNION ALL

SELECT 'ExtremeEventType', COUNT_BIG(*)
FROM dbo.ExtremeEventType

UNION ALL

SELECT 'ExtremeWeatherEvent', COUNT_BIG(*)
FROM dbo.ExtremeWeatherEvent;


SELECT
    name AS FileName,
    type_desc AS FileType,
    size / 128.0 AS SizeMB
FROM sys.database_files;