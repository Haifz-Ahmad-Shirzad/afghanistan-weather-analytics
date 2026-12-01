USE AfghanistanWeatherDW;
GO

IF SCHEMA_ID('viz') IS NULL
    EXEC('CREATE SCHEMA viz');
GO



CREATE OR ALTER VIEW viz.TemperatureAnalysis
AS

SELECT
    t.StationKey,
    t.DateKey,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    d.FullDate,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    t.ObservationCount,
    t.ValidCount,
    t.MissingCount,
    t.TemperatureSum,
    t.AvgTemperature,
    t.MinTemperature,
    t.MaxTemperature,
    t.ExtremeHeatCount,
    t.ExtremeColdCount

FROM mart.TemperatureMart AS t

JOIN gold.DimWeatherStation AS s
    ON t.StationKey = s.StationKey

JOIN gold.DimLocation AS l
    ON t.LocationKey = l.LocationKey

JOIN gold.DimDate AS d
    ON t.DateKey = d.DateKey;
GO


CREATE OR ALTER VIEW viz.HumidityAnalysis
AS

SELECT
    h.StationKey,
    h.DateKey,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    d.FullDate,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    h.ObservationCount,
    h.ValidCount,
    h.MissingCount,
    h.HumiditySum,
    h.AvgHumidity,
    h.MinHumidity,
    h.MaxHumidity

FROM mart.HumidityMart AS h

JOIN gold.DimWeatherStation AS s
    ON h.StationKey = s.StationKey

JOIN gold.DimLocation AS l
    ON h.LocationKey = l.LocationKey

JOIN gold.DimDate AS d
    ON h.DateKey = d.DateKey;
GO


CREATE OR ALTER VIEW viz.RainfallAnalysis
AS

SELECT
    r.StationKey,
    r.DateKey,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    d.FullDate,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    r.ObservationCount,
    r.ValidCount,
    r.MissingCount,
    r.TotalRainfall,
    r.AvgRainfall,
    r.MinRainfall,
    r.MaxRainfall,
    r.HeavyRainfallCount

FROM mart.RainfallMart AS r

JOIN gold.DimWeatherStation AS s
    ON r.StationKey = s.StationKey

JOIN gold.DimLocation AS l
    ON r.LocationKey = l.LocationKey

JOIN gold.DimDate AS d
    ON r.DateKey = d.DateKey;
GO


CREATE OR ALTER VIEW viz.PressureAnalysis
AS

SELECT
    p.StationKey,
    p.DateKey,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    d.FullDate,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    p.ObservationCount,
    p.ValidCount,
    p.MissingCount,
    p.PressureSum,
    p.AvgPressure,
    p.MinPressure,
    p.MaxPressure

FROM mart.PressureMart AS p

JOIN gold.DimWeatherStation AS s
    ON p.StationKey = s.StationKey

JOIN gold.DimLocation AS l
    ON p.LocationKey = l.LocationKey

JOIN gold.DimDate AS d
    ON p.DateKey = d.DateKey;
GO


CREATE OR ALTER VIEW viz.WeatherOverview
AS

SELECT
    t.StationKey,
    t.DateKey,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    d.FullDate,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    t.ObservationCount,

    -- Temperature
    t.TemperatureSum,
    t.ValidCount AS TemperatureValidCount,
    t.AvgTemperature,
    t.MinTemperature,
    t.MaxTemperature,

    -- Humidity
    h.HumiditySum,
    h.ValidCount AS HumidityValidCount,
    h.AvgHumidity,
    h.MinHumidity,
    h.MaxHumidity,

    -- Rainfall
    r.TotalRainfall,
    r.ValidCount AS RainfallValidCount,
    r.AvgRainfall,
    r.MinRainfall,
    r.MaxRainfall,

    -- Wind speed
    w.WindSpeedSum,
    w.ValidCount AS WindValidCount,
    w.AvgWindSpeed,
    w.MinWindSpeed,
    w.MaxWindSpeed,

    -- Atmospheric pressure
    p.PressureSum,
    p.ValidCount AS PressureValidCount,
    p.AvgPressure,
    p.MinPressure,
    p.MaxPressure,

    -- Extreme weather events
    t.ExtremeHeatCount,
    t.ExtremeColdCount,
    r.HeavyRainfallCount,
    w.StrongWindCount,

    (
        t.ExtremeHeatCount
        + t.ExtremeColdCount
        + r.HeavyRainfallCount
        + w.StrongWindCount
    ) AS TotalExtremeEvents

FROM mart.TemperatureMart AS t

JOIN mart.HumidityMart AS h
    ON t.StationKey = h.StationKey
    AND t.DateKey = h.DateKey

JOIN mart.RainfallMart AS r
    ON t.StationKey = r.StationKey
    AND t.DateKey = r.DateKey

JOIN mart.WindSpeedMart AS w
    ON t.StationKey = w.StationKey
    AND t.DateKey = w.DateKey

JOIN mart.PressureMart AS p
    ON t.StationKey = p.StationKey
    AND t.DateKey = p.DateKey

JOIN gold.DimWeatherStation AS s
    ON t.StationKey = s.StationKey

JOIN gold.DimLocation AS l
    ON t.LocationKey = l.LocationKey

JOIN gold.DimDate AS d
    ON t.DateKey = d.DateKey;
GO

PRINT 'All six visualization views created successfully.';




USE AfghanistanWeatherDW;
GO

CREATE OR ALTER VIEW viz.WindSpeedAnalysis
AS

SELECT
    w.StationKey,
    w.DateKey,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    d.FullDate,
    d.YearNumber AS [Year],
    d.MonthNumber,
    d.MonthName,
    d.SeasonName AS Season,

    w.ObservationCount,
    w.ValidCount,
    w.MissingCount,
    w.WindSpeedSum,
    w.AvgWindSpeed,
    w.MinWindSpeed,
    w.MaxWindSpeed,
    w.StrongWindCount

FROM mart.WindSpeedMart AS w

JOIN gold.DimWeatherStation AS s
    ON w.StationKey = s.StationKey

JOIN gold.DimLocation AS l
    ON w.LocationKey = l.LocationKey

JOIN gold.DimDate AS d
    ON w.DateKey = d.DateKey;
GO

PRINT 'WindSpeedAnalysis view created successfully.';

