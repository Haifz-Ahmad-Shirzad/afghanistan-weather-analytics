USE AfghanistanWeatherDW;
GO

CREATE TABLE mart.TemperatureMart
(
    StationKey INT NOT NULL,
    DateKey INT NOT NULL,
    LocationKey INT NOT NULL,

    ObservationCount INT NOT NULL,
    ValidCount INT NOT NULL,
    MissingCount INT NOT NULL,

    TemperatureSum DECIMAL(18,2) NULL,
    MinTemperature DECIMAL(5,2) NULL,
    MaxTemperature DECIMAL(5,2) NULL,
    AvgTemperature DECIMAL(10,4) NULL,

    ExtremeHeatCount INT NOT NULL,
    ExtremeColdCount INT NOT NULL,

    CONSTRAINT PK_TemperatureMart
        PRIMARY KEY (StationKey, DateKey),

    CONSTRAINT FK_TemperatureMart_Station
        FOREIGN KEY (StationKey)
        REFERENCES gold.DimWeatherStation(StationKey),

    CONSTRAINT FK_TemperatureMart_Date
        FOREIGN KEY (DateKey)
        REFERENCES gold.DimDate(DateKey),

    CONSTRAINT FK_TemperatureMart_Location
        FOREIGN KEY (LocationKey)
        REFERENCES gold.DimLocation(LocationKey)
);
GO


CREATE TABLE mart.HumidityMart
(
    StationKey INT NOT NULL,
    DateKey INT NOT NULL,
    LocationKey INT NOT NULL,

    ObservationCount INT NOT NULL,
    ValidCount INT NOT NULL,
    MissingCount INT NOT NULL,

    HumiditySum DECIMAL(18,2) NULL,
    MinHumidity DECIMAL(5,2) NULL,
    MaxHumidity DECIMAL(5,2) NULL,
    AvgHumidity DECIMAL(10,4) NULL,

    CONSTRAINT PK_HumidityMart
        PRIMARY KEY (StationKey, DateKey),

    CONSTRAINT FK_HumidityMart_Station
        FOREIGN KEY (StationKey)
        REFERENCES gold.DimWeatherStation(StationKey),

    CONSTRAINT FK_HumidityMart_Date
        FOREIGN KEY (DateKey)
        REFERENCES gold.DimDate(DateKey),

    CONSTRAINT FK_HumidityMart_Location
        FOREIGN KEY (LocationKey)
        REFERENCES gold.DimLocation(LocationKey)
);
GO


CREATE TABLE mart.RainfallMart
(
    StationKey INT NOT NULL,
    DateKey INT NOT NULL,
    LocationKey INT NOT NULL,

    ObservationCount INT NOT NULL,
    ValidCount INT NOT NULL,
    MissingCount INT NOT NULL,

    TotalRainfall DECIMAL(18,2) NULL,
    MinRainfall DECIMAL(8,2) NULL,
    MaxRainfall DECIMAL(8,2) NULL,
    AvgRainfall DECIMAL(12,4) NULL,

    HeavyRainfallCount INT NOT NULL,

    CONSTRAINT PK_RainfallMart
        PRIMARY KEY (StationKey, DateKey),

    CONSTRAINT FK_RainfallMart_Station
        FOREIGN KEY (StationKey)
        REFERENCES gold.DimWeatherStation(StationKey),

    CONSTRAINT FK_RainfallMart_Date
        FOREIGN KEY (DateKey)
        REFERENCES gold.DimDate(DateKey),

    CONSTRAINT FK_RainfallMart_Location
        FOREIGN KEY (LocationKey)
        REFERENCES gold.DimLocation(LocationKey)
);
GO


CREATE TABLE mart.WindSpeedMart
(
    StationKey INT NOT NULL,
    DateKey INT NOT NULL,
    LocationKey INT NOT NULL,

    ObservationCount INT NOT NULL,
    ValidCount INT NOT NULL,
    MissingCount INT NOT NULL,

    WindSpeedSum DECIMAL(18,2) NULL,
    MinWindSpeed DECIMAL(6,2) NULL,
    MaxWindSpeed DECIMAL(6,2) NULL,
    AvgWindSpeed DECIMAL(12,4) NULL,

    StrongWindCount INT NOT NULL,

    CONSTRAINT PK_WindSpeedMart
        PRIMARY KEY (StationKey, DateKey),

    CONSTRAINT FK_WindSpeedMart_Station
        FOREIGN KEY (StationKey)
        REFERENCES gold.DimWeatherStation(StationKey),

    CONSTRAINT FK_WindSpeedMart_Date
        FOREIGN KEY (DateKey)
        REFERENCES gold.DimDate(DateKey),

    CONSTRAINT FK_WindSpeedMart_Location
        FOREIGN KEY (LocationKey)
        REFERENCES gold.DimLocation(LocationKey)
);
GO


CREATE TABLE mart.PressureMart
(
    StationKey INT NOT NULL,
    DateKey INT NOT NULL,
    LocationKey INT NOT NULL,

    ObservationCount INT NOT NULL,
    ValidCount INT NOT NULL,
    MissingCount INT NOT NULL,

    PressureSum DECIMAL(18,2) NULL,
    MinPressure DECIMAL(7,2) NULL,
    MaxPressure DECIMAL(7,2) NULL,
    AvgPressure DECIMAL(12,4) NULL,

    CONSTRAINT PK_PressureMart
        PRIMARY KEY (StationKey, DateKey),

    CONSTRAINT FK_PressureMart_Station
        FOREIGN KEY (StationKey)
        REFERENCES gold.DimWeatherStation(StationKey),

    CONSTRAINT FK_PressureMart_Date
        FOREIGN KEY (DateKey)
        REFERENCES gold.DimDate(DateKey),

    CONSTRAINT FK_PressureMart_Location
        FOREIGN KEY (LocationKey)
        REFERENCES gold.DimLocation(LocationKey)
);
GO

PRINT 'Five physical Data Marts created successfully.';
GO


SELECT
    t.name AS TableName,
    COUNT(c.column_id) AS TotalColumns
FROM sys.tables AS t
INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE SCHEMA_NAME(t.schema_id) = 'mart'
GROUP BY t.name
ORDER BY t.name;
GO


SELECT
    COUNT(*) AS TotalDataMarts
FROM sys.tables
WHERE SCHEMA_NAME(schema_id) = 'mart';
GO


SELECT
    COUNT(*) AS TotalPrimaryKeys
FROM sys.key_constraints
WHERE type = 'PK'
AND OBJECT_SCHEMA_NAME(parent_object_id) = 'mart';
GO


SELECT
    COUNT(*) AS TotalForeignKeys
FROM sys.foreign_keys
WHERE OBJECT_SCHEMA_NAME(parent_object_id) = 'mart';
GO

