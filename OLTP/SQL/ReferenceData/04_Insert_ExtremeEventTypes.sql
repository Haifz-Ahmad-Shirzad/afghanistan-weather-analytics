USE AfghanistanWeatherOLTP;
GO

SET IDENTITY_INSERT dbo.ExtremeEventType ON;

INSERT INTO dbo.ExtremeEventType
    (event_type_id, event_type_name, description)
VALUES
    (1, N'Extreme Heat', 
        N'Temperature of 45 Celsius or higher'),

    (2, N'Extreme Cold', 
        N'Temperature of -25 Celsius or lower'),

    (3, N'Heavy Rainfall', 
        N'Hourly rainfall of 15 mm or higher'),

    (4, N'Strong Wind', 
        N'Wind speed of 50 km/h or higher');

SET IDENTITY_INSERT dbo.ExtremeEventType OFF;
GO

SELECT *
FROM dbo.ExtremeEventType
ORDER BY event_type_id;