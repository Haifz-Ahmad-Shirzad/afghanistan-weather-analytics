USE AfghanistanWeatherDW;
GO

CREATE NONCLUSTERED INDEX IX_Gold_Fact_Date
ON gold.FactWeatherObservation(DateKey);
GO

CREATE NONCLUSTERED INDEX IX_Gold_Fact_Time
ON gold.FactWeatherObservation(TimeKey);
GO

CREATE NONCLUSTERED INDEX IX_Gold_Fact_Location
ON gold.FactWeatherObservation(LocationKey);
GO

CREATE NONCLUSTERED INDEX IX_Gold_Fact_Condition
ON gold.FactWeatherObservation(WeatherConditionKey);
GO

CREATE NONCLUSTERED INDEX IX_Gold_Location_Province
ON gold.DimLocation(Province_id);
GO

PRINT '5 Gold performance indexes created successfully.';
GO



SELECT
    CASE o.type
        WHEN 'PK' THEN 'Primary Key'
        WHEN 'F' THEN 'Foreign Key'
        WHEN 'UQ' THEN 'Unique Constraint'
    END AS ConstraintType,

    COUNT(*) AS TotalConstraints

FROM sys.objects AS o

INNER JOIN sys.tables AS t
    ON o.parent_object_id = t.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'gold'
  AND o.type IN ('PK', 'F', 'UQ')

GROUP BY o.type;
GO


SELECT
    COUNT(*) AS DisabledOrUntrustedForeignKeys

FROM sys.foreign_keys

WHERE OBJECT_SCHEMA_NAME(parent_object_id) = 'gold'
  AND
  (
      is_disabled = 1
      OR is_not_trusted = 1
  );
GO



SELECT
    t.name AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    i.is_unique AS IsUnique

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'gold'
  AND i.index_id > 0

ORDER BY t.name, i.index_id;
GO


SELECT
    COUNT(*) AS TotalGoldIndexes

FROM sys.indexes AS i

INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'gold'
  AND i.index_id > 0;
GO


SELECT
    t.name AS TableName,
    SUM(p.row_count) AS TotalRecords

FROM sys.tables AS t

INNER JOIN sys.dm_db_partition_stats AS p
    ON t.object_id = p.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'gold'
  AND p.index_id IN (0, 1)

GROUP BY t.name

ORDER BY t.name;
GO




SELECT
    d.YearNumber,

    COUNT_BIG(*) AS ActualObservations,

    CAST(
        CASE
            WHEN d.YearNumber = 2024
                THEN 366
            ELSE 365
        END AS BIGINT
    ) * 100 * 24 AS ExpectedObservations,

    CAST(
        CASE
            WHEN d.YearNumber = 2024
                THEN 366
            ELSE 365
        END AS BIGINT
    ) * 100 * 24
    - COUNT_BIG(*) AS MissingObservations

FROM gold.FactWeatherObservation AS f

INNER JOIN gold.DimDate AS d
    ON f.DateKey = d.DateKey

GROUP BY d.YearNumber

ORDER BY d.YearNumber;
GO


DBCC CHECKDB ('AfghanistanWeatherDW')
WITH NO_INFOMSGS, ALL_ERRORMSGS;
GO



DECLARE @BackupPath NVARCHAR(500);

SET @BackupPath =
    'C:\DWBackups\AfghanistanWeatherDW_Gold_'
    + CONVERT(CHAR(8), GETDATE(), 112)
    + '_'
    + REPLACE(
        CONVERT(CHAR(8), GETDATE(), 108),
        ':',
        ''
    )
    + '.bak';

BACKUP DATABASE AfghanistanWeatherDW

TO DISK = @BackupPath

WITH
    COMPRESSION,
    CHECKSUM,
    INIT,
    STATS = 10;


RESTORE VERIFYONLY

FROM DISK = @BackupPath

WITH CHECKSUM;


SELECT @BackupPath AS BackupFile;
GO