USE master;
GO

-- 1. Change recovery model

ALTER DATABASE AfghanistanWeatherOLTP
SET RECOVERY SIMPLE;
GO

USE AfghanistanWeatherOLTP;
GO

-- 2. Checkpoint

CHECKPOINT;
GO

-- 3. One-time transaction log shrink

DBCC SHRINKFILE
(
    AfghanistanWeatherOLTP_log,
    512
);
GO

-- 4. Configure predictable log growth

ALTER DATABASE AfghanistanWeatherOLTP
MODIFY FILE
(
    NAME = AfghanistanWeatherOLTP_log,
    FILEGROWTH = 256MB
);
GO

-- 5. Verify physical file sizes

SELECT
    name AS FileName,
    type_desc AS FileType,
    CAST(size * 8.0 / 1024 AS DECIMAL(12,2))
        AS SizeMB
FROM sys.database_files;
GO

-- 6. Verify recovery model

SELECT
    name AS DatabaseName,
    recovery_model_desc AS RecoveryModel,
    log_reuse_wait_desc AS LogReuseStatus
FROM sys.databases
WHERE name = 'AfghanistanWeatherOLTP';
GO