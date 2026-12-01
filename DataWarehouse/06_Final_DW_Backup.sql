USE master;
GO

-- 1. Check database integrity

DBCC CHECKDB ('AfghanistanWeatherDW')
WITH NO_INFOMSGS, ALL_ERRORMSGS;
GO


-- 2. Generate a unique backup filename

DECLARE @BackupPath NVARCHAR(500);

SET @BackupPath =
    N'C:\DWBackups\AfghanistanWeatherDW_Final_'
    + CONVERT(CHAR(8), GETDATE(), 112)
    + N'_'
    + REPLACE(CONVERT(CHAR(8), GETDATE(), 108), ':', '')
    + N'.bak';


-- 3. Create the final database backup

BACKUP DATABASE AfghanistanWeatherDW
TO DISK = @BackupPath
WITH
    COMPRESSION,
    CHECKSUM,
    INIT,
    STATS = 10;


-- 4. Verify backup readability and checksums

RESTORE VERIFYONLY
FROM DISK = @BackupPath
WITH CHECKSUM;


-- 5. Display backup location

SELECT @BackupPath AS FinalBackupPath;
GO


-- 6. Review backup history

SELECT TOP (10)
    database_name,
    backup_start_date,
    backup_finish_date,

    CAST(
        backup_size / 1048576.0
        AS DECIMAL(12,2)
    ) AS BackupSizeMB,

    CAST(
        compressed_backup_size / 1048576.0
        AS DECIMAL(12,2)
    ) AS CompressedSizeMB,

    has_backup_checksums

FROM msdb.dbo.backupset

WHERE database_name = 'AfghanistanWeatherDW'
  AND type = 'D'

ORDER BY backup_finish_date DESC;
GO