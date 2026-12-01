CREATE TABLE gold.DimDate
(
    DateKey INT PRIMARY KEY,
    FullDate DATE NOT NULL UNIQUE,
    DayNumber TINYINT NOT NULL,
    MonthNumber TINYINT NOT NULL,
    MonthName NVARCHAR(15) NOT NULL,
    QuarterNumber TINYINT NOT NULL,
    YearNumber SMALLINT NOT NULL,
    SeasonName NVARCHAR(15) NOT NULL
);
GO


CREATE TABLE gold.DimTime
(
    TimeKey INT PRIMARY KEY,
    HourNumber TINYINT NOT NULL UNIQUE,
    HourLabel VARCHAR(5) NOT NULL,
    DayPeriod NVARCHAR(15) NOT NULL
);
GO


CREATE TABLE gold.DimWeatherStation
(
    StationKey INT IDENTITY(1,1) PRIMARY KEY,
    StationID INT NOT NULL UNIQUE,
    StationName NVARCHAR(150) NOT NULL,
    Latitude DECIMAL(9,6) NULL,
    Longitude DECIMAL(9,6) NULL,
    Elevation DECIMAL(8,2) NULL
);
GO


CREATE TABLE gold.DimLocation
(
    LocationKey INT IDENTITY(1,1) PRIMARY KEY,
    DistrictID INT NOT NULL UNIQUE,
    DistrictName NVARCHAR(100) NOT NULL,
    Province_id INT NOT NULL,
    Province_name NVARCHAR(100) NOT NULL
);
GO


CREATE TABLE gold.DimWeatherCondition
(
    WeatherConditionKey INT IDENTITY(1,1)
        PRIMARY KEY,

    Condition_id INT NOT NULL UNIQUE,
    Condition_name NVARCHAR(50) NOT NULL,
    Description NVARCHAR(255) NULL
);
GO

PRINT '5 Gold dimension tables created.';
GO




CREATE TABLE gold.FactWeatherObservation
(
    WeatherObservationKey BIGINT
        IDENTITY(1,1) PRIMARY KEY,

    Observation_id BIGINT NOT NULL UNIQUE,

    -- Dimension keys

    DateKey INT NOT NULL,
    TimeKey INT NOT NULL,
    StationKey INT NOT NULL,
    LocationKey INT NOT NULL,
    WeatherConditionKey INT NOT NULL,

    -- Five measures

    Temperature DECIMAL(5,2) NULL,
    Humidity DECIMAL(5,2) NULL,
    Rainfall DECIMAL(8,2) NULL,
    WindSpeed DECIMAL(6,2) NULL,
    AtmosphericPressure DECIMAL(7,2) NULL,

    -- Relationships

    CONSTRAINT FK_Gold_Fact_Date
        FOREIGN KEY (DateKey)
        REFERENCES gold.DimDate(DateKey),

    CONSTRAINT FK_Gold_Fact_Time
        FOREIGN KEY (TimeKey)
        REFERENCES gold.DimTime(TimeKey),

    CONSTRAINT FK_Gold_Fact_Station
        FOREIGN KEY (StationKey)
        REFERENCES gold.DimWeatherStation(StationKey),

    CONSTRAINT FK_Gold_Fact_Location
        FOREIGN KEY (LocationKey)
        REFERENCES gold.DimLocation(LocationKey),

    CONSTRAINT FK_Gold_Fact_Condition
        FOREIGN KEY (WeatherConditionKey)
        REFERENCES gold.DimWeatherCondition(
            WeatherConditionKey
        ),

    -- Enforce hourly grain

    CONSTRAINT UQ_Gold_Fact_Grain
        UNIQUE (StationKey, DateKey, TimeKey)
);
GO

PRINT 'Gold fact table created successfully.';
GO



SELECT
    t.name AS TableName,
    COUNT(c.column_id) AS TotalColumns

FROM sys.tables AS t

INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id

WHERE SCHEMA_NAME(t.schema_id) = 'gold'

GROUP BY t.name

ORDER BY t.name;
GO


SELECT
    name AS ForeignKeyName,
    OBJECT_NAME(parent_object_id) AS FactTable,
    OBJECT_NAME(referenced_object_id) AS DimensionTable

FROM sys.foreign_keys

WHERE OBJECT_SCHEMA_NAME(parent_object_id) = 'gold';
GO



