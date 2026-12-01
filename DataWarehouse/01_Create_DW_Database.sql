-- ============================================
-- Afghanistan Weather Data Warehouse
-- Step 1: Database and schema creation
-- ============================================

USE master;
GO

-- Create Data Warehouse database

IF DB_ID(N'AfghanistanWeatherDW') IS NULL
BEGIN
    CREATE DATABASE AfghanistanWeatherDW;
END;
GO

-- Select Data Warehouse database

USE AfghanistanWeatherDW;
GO

-- Create Bronze schema

IF SCHEMA_ID(N'bronze') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA bronze AUTHORIZATION dbo');
END;
GO

-- Create Silver schema

IF SCHEMA_ID(N'silver') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA silver AUTHORIZATION dbo');
END;
GO

-- Create Gold schema

IF SCHEMA_ID(N'gold') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA gold AUTHORIZATION dbo');
END;
GO

-- Verify database

SELECT
    name AS DatabaseName,
    state_desc AS DatabaseStatus,
    recovery_model_desc AS RecoveryModel
FROM sys.databases
WHERE name = N'AfghanistanWeatherDW';
GO

-- Verify Medallion schemas

SELECT
    DB_NAME() AS CurrentDatabase,
    name AS SchemaName,
    USER_NAME(principal_id) AS SchemaOwner
FROM sys.schemas
WHERE name IN (N'bronze', N'silver', N'gold')
ORDER BY schema_id;
GO

-- Verify existing table count

SELECT COUNT(*) AS TotalTables
FROM sys.tables;
GO