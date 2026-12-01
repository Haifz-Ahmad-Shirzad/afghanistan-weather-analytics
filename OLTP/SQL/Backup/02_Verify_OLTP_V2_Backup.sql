USE master;
GO

-- Verify full OLTP database backup

RESTORE VERIFYONLY
FROM DISK =
    N'C:\DWBackups\AfghanistanWeatherOLTP_V2_20261129_202453.bak'
WITH CHECKSUM;
GO