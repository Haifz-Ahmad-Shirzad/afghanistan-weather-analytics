USE master;
GO

-- Configure Data Warehouse data file

ALTER DATABASE AfghanistanWeatherDW
MODIFY FILE
(
    NAME = N'AfghanistanWeatherDW',
    SIZE = 1024MB,
    FILEGROWTH = 256MB
);
GO

-- Configure transaction log file

ALTER DATABASE AfghanistanWeatherDW
MODIFY FILE
(
    NAME = N'AfghanistanWeatherDW_log',
    SIZE = 512MB,
    FILEGROWTH = 256MB
);
GO