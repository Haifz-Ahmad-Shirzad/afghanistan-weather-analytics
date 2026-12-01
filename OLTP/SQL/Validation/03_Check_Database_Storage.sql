USE AfghanistanWeatherOLTP;
GO

SELECT
    name AS FileName,
    type_desc AS FileType,
    physical_name AS FilePath,
    size * 8.0 / 1024 AS SizeMB
FROM sys.database_files;