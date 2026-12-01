USE AfghanistanWeatherOLTP;
GO

SET IDENTITY_INSERT dbo.WeatherCondition ON;

INSERT INTO dbo.WeatherCondition
    (condition_id, condition_name, description)
VALUES
    (1, N'Clear', N'Clear sky or minimal cloud cover'),
    (2, N'Partly Cloudy', N'Partially covered by clouds'),
    (3, N'Cloudy', N'Mostly cloudy sky'),
    (4, N'Rainy', N'Rainfall observed'),
    (5, N'Heavy Rain', N'Intense rainfall'),
    (6, N'Snowy', N'Snowfall observed'),
    (7, N'Foggy', N'Reduced visibility due to fog'),
    (8, N'Stormy', N'Strong wind or storm conditions');

SET IDENTITY_INSERT dbo.WeatherCondition OFF;
GO

SELECT *
FROM dbo.WeatherCondition
ORDER BY condition_id;