USE master;
GO

-- Full backup of AfghanistanWeatherOLTP

DECLARE @BackupPath NVARCHAR(500);

SET @BackupPath =
    N'C:\DWBackups\AfghanistanWeatherOLTP_V2_'
    + CONVERT(VARCHAR(8), GETDATE(), 112)
    + '_'
    + REPLACE(CONVERT(VARCHAR(8), GETDATE(), 108), ':', '')
    + '.bak';

BACKUP DATABASE AfghanistanWeatherOLTP
TO DISK = @BackupPath
WITH
    COMPRESSION,
    CHECKSUM,
    STATS = 10;

SELECT @BackupPath AS BackupFilePath;
GO