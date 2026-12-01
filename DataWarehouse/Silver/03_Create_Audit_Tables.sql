/*
=====================================================
Project: Afghanistan Weather Data Warehouse
Layer: Silver
Script: 03_Create_Audit_Tables.sql
Purpose: Create data quality and audit tables
Execution: Fresh warehouse setup only
=====================================================
*/

USE AfghanistanWeatherDW;
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Prevent accidental recreation
    IF EXISTS (
        SELECT 1
        FROM sys.tables
        WHERE schema_id = SCHEMA_ID('silver')
          AND name IN (
              'DataQualityAudit',
              'RejectedRecords',
              'ObservationDuplicateMap'
          )
    )
        THROW 50001, 'Silver audit tables already exist.', 1;

    -- 1. Data Quality Audit
    CREATE TABLE silver.DataQualityAudit
    (
        audit_id BIGINT IDENTITY(1,1) NOT NULL,
        source_table NVARCHAR(128) NOT NULL,
        source_record_id BIGINT NOT NULL,
        column_name NVARCHAR(128) NULL,
        issue_type NVARCHAR(100) NOT NULL,
        original_value NVARCHAR(500) NULL,
        cleaned_value NVARCHAR(500) NULL,
        action_taken NVARCHAR(50) NOT NULL,

        audit_datetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_DataQualityAudit
            PRIMARY KEY (audit_id)
    );

    -- 2. Rejected Records
    CREATE TABLE silver.RejectedRecords
    (
        rejection_id BIGINT IDENTITY(1,1) NOT NULL,
        source_table NVARCHAR(128) NOT NULL,
        source_record_id BIGINT NOT NULL,
        rejection_reason NVARCHAR(500) NOT NULL,

        rejected_datetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_RejectedRecords
            PRIMARY KEY (rejection_id),

        CONSTRAINT UQ_Silver_RejectedRecords_Source
            UNIQUE (source_table, source_record_id)
    );

    -- 3. Observation Duplicate Mapping
    CREATE TABLE silver.ObservationDuplicateMap
    (
        duplicate_observation_id BIGINT NOT NULL,
        canonical_observation_id BIGINT NOT NULL,

        mapped_datetime DATETIME2(0)
            NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Silver_ObservationDuplicateMap
            PRIMARY KEY (duplicate_observation_id),

        CONSTRAINT FK_Silver_Duplicate_Canonical
            FOREIGN KEY (canonical_observation_id)
            REFERENCES silver.WeatherObservation(observation_id),

        CONSTRAINT CK_Silver_DuplicateMap_DifferentIDs
            CHECK (
                duplicate_observation_id
                <> canonical_observation_id
            )
    );

    COMMIT TRANSACTION;

    PRINT 'Silver audit tables created successfully.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO