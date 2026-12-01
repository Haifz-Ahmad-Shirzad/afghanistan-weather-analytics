USE AfghanistanWeatherDW;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    ALTER TABLE silver.District
    WITH CHECK ADD CONSTRAINT FK_Silver_District_Province
    FOREIGN KEY (province_id)
    REFERENCES silver.Province(province_id);


    ALTER TABLE silver.WeatherStation
    WITH CHECK ADD CONSTRAINT FK_Silver_Station_District
    FOREIGN KEY (district_id)
    REFERENCES silver.District(district_id);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT FK_Silver_Observation_Station
    FOREIGN KEY (station_id)
    REFERENCES silver.WeatherStation(station_id);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT FK_Silver_Observation_Condition
    FOREIGN KEY (condition_id)
    REFERENCES silver.WeatherCondition(condition_id);


    ALTER TABLE silver.ExtremeWeatherEvent
    WITH CHECK ADD CONSTRAINT FK_Silver_Event_Observation
    FOREIGN KEY (observation_id)
    REFERENCES silver.WeatherObservation(observation_id);


    ALTER TABLE silver.ExtremeWeatherEvent
    WITH CHECK ADD CONSTRAINT FK_Silver_Event_Type
    FOREIGN KEY (event_type_id)
    REFERENCES silver.ExtremeEventType(event_type_id);


    ALTER TABLE silver.ObservationDuplicateMap
    WITH CHECK ADD CONSTRAINT FK_Silver_Duplicate_Canonical
    FOREIGN KEY (canonical_observation_id)
    REFERENCES silver.WeatherObservation(observation_id);


    COMMIT TRANSACTION;

    PRINT '7 Silver foreign keys created successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    ALTER TABLE silver.Province
    ADD CONSTRAINT UQ_Silver_Province_Name
    UNIQUE (province_name);


    ALTER TABLE silver.District
    ADD CONSTRAINT UQ_Silver_District_Province_Name
    UNIQUE (province_id, district_name);


    ALTER TABLE silver.WeatherCondition
    ADD CONSTRAINT UQ_Silver_Condition_Name
    UNIQUE (condition_name);


    ALTER TABLE silver.ExtremeEventType
    ADD CONSTRAINT UQ_Silver_EventType_Name
    UNIQUE (event_type_name);


    ALTER TABLE silver.WeatherObservation
    ADD CONSTRAINT UQ_Silver_Observation_Grain
    UNIQUE (station_id, observation_datetime);


    ALTER TABLE silver.ExtremeWeatherEvent
    ADD CONSTRAINT UQ_Silver_Event_Grain
    UNIQUE (observation_id, event_type_id);


    COMMIT TRANSACTION;

    PRINT '6 Silver unique constraints created successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    ALTER TABLE silver.WeatherStation
    WITH CHECK ADD CONSTRAINT CK_Silver_Station_Latitude
    CHECK (latitude BETWEEN -90 AND 90);


    ALTER TABLE silver.WeatherStation
    WITH CHECK ADD CONSTRAINT CK_Silver_Station_Longitude
    CHECK (longitude BETWEEN -180 AND 180);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Temperature
    CHECK (temperature BETWEEN -40 AND 55);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Humidity
    CHECK (humidity BETWEEN 0 AND 100);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Rainfall
    CHECK (rainfall >= 0);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_WindSpeed
    CHECK (wind_speed >= 0);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Pressure
    CHECK (atmospheric_pressure > 0);


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Unit
    CHECK (temperature_unit = 'C');


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Period
    CHECK
    (
        observation_datetime >= '20210101'
        AND observation_datetime < '20260101'
    );


    ALTER TABLE silver.WeatherObservation
    WITH CHECK ADD CONSTRAINT CK_Silver_Observation_Hour
    CHECK
    (
        DATEPART(MINUTE, observation_datetime) = 0
        AND DATEPART(SECOND, observation_datetime) = 0
    );


    ALTER TABLE silver.ExtremeWeatherEvent
    WITH CHECK ADD CONSTRAINT CK_Silver_Event_Severity
    CHECK
    (
        severity_level IN
        ('Low', 'Moderate', 'High', 'Critical')
    );


    COMMIT TRANSACTION;

    PRINT '11 Silver CHECK constraints created successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO



CREATE NONCLUSTERED INDEX IX_Silver_Station_District
ON silver.WeatherStation(district_id);
GO

CREATE NONCLUSTERED INDEX IX_Silver_Observation_DateTime
ON silver.WeatherObservation(observation_datetime);
GO

CREATE NONCLUSTERED INDEX IX_Silver_Observation_Condition
ON silver.WeatherObservation(condition_id);
GO

CREATE NONCLUSTERED INDEX IX_Silver_Event_Type
ON silver.ExtremeWeatherEvent(event_type_id);
GO

CREATE NONCLUSTERED INDEX IX_Silver_Audit_Source
ON silver.DataQualityAudit
(
    source_table,
    source_record_id
);
GO

CREATE NONCLUSTERED INDEX IX_Silver_Duplicate_Canonical
ON silver.ObservationDuplicateMap
(
    canonical_observation_id
);
GO

PRINT '6 Silver performance indexes created.';
GO


SELECT
    CASE o.type
        WHEN 'PK' THEN 'Primary Key'
        WHEN 'F' THEN 'Foreign Key'
        WHEN 'UQ' THEN 'Unique Constraint'
        WHEN 'C' THEN 'Check Constraint'
        WHEN 'D' THEN 'Default Constraint'
    END AS ConstraintType,

    COUNT(*) AS TotalConstraints

FROM sys.objects AS o

INNER JOIN sys.tables AS t
    ON o.parent_object_id = t.object_id

INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id

WHERE s.name = 'silver'
  AND o.type IN ('PK', 'F', 'UQ', 'C', 'D')

GROUP BY o.type;
GO


SELECT
    COUNT(*) AS DisabledOrUntrustedForeignKeys

FROM sys.foreign_keys AS f

INNER JOIN sys.tables AS t
    ON f.parent_object_id = t.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'silver'

  AND
  (
      f.is_disabled = 1
      OR f.is_not_trusted = 1
  );
GO


SELECT
    COUNT(*) AS DisabledOrUntrustedCheckConstraints

FROM sys.check_constraints AS c

INNER JOIN sys.tables AS t
    ON c.parent_object_id = t.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'silver'

  AND
  (
      c.is_disabled = 1
      OR c.is_not_trusted = 1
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

WHERE SCHEMA_NAME(t.schema_id) = 'silver'
  AND i.index_id > 0

ORDER BY t.name, i.index_id;
GO