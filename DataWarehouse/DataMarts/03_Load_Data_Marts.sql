USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DROP TABLE IF EXISTS #DailyWeather;
DROP TABLE IF EXISTS #DailyEvents;

BEGIN TRY

    BEGIN TRANSACTION;

    -- Prevent accidental duplicate loading

    IF EXISTS (SELECT 1 FROM mart.TemperatureMart)
    OR EXISTS (SELECT 1 FROM mart.HumidityMart)
    OR EXISTS (SELECT 1 FROM mart.RainfallMart)
    OR EXISTS (SELECT 1 FROM mart.WindSpeedMart)
    OR EXISTS (SELECT 1 FROM mart.PressureMart)
        THROW 50001, 'Data Marts are not empty.', 1;


    -- Step 1: Aggregate hourly weather observations

    SELECT
        StationKey,
        DateKey,
        LocationKey,

        COUNT(*) AS ObservationCount,

        -- Temperature
        COUNT(Temperature) AS TemperatureValid,
        SUM(Temperature) AS TemperatureSum,
        MIN(Temperature) AS MinTemperature,
        MAX(Temperature) AS MaxTemperature,
        AVG(Temperature) AS AvgTemperature,

        -- Humidity
        COUNT(Humidity) AS HumidityValid,
        SUM(Humidity) AS HumiditySum,
        MIN(Humidity) AS MinHumidity,
        MAX(Humidity) AS MaxHumidity,
        AVG(Humidity) AS AvgHumidity,

        -- Rainfall
        COUNT(Rainfall) AS RainfallValid,
        SUM(Rainfall) AS TotalRainfall,
        MIN(Rainfall) AS MinRainfall,
        MAX(Rainfall) AS MaxRainfall,
        AVG(Rainfall) AS AvgRainfall,

        -- Wind Speed
        COUNT(WindSpeed) AS WindSpeedValid,
        SUM(WindSpeed) AS WindSpeedSum,
        MIN(WindSpeed) AS MinWindSpeed,
        MAX(WindSpeed) AS MaxWindSpeed,
        AVG(WindSpeed) AS AvgWindSpeed,

        -- Atmospheric Pressure
        COUNT(AtmosphericPressure) AS PressureValid,
        SUM(AtmosphericPressure) AS PressureSum,
        MIN(AtmosphericPressure) AS MinPressure,
        MAX(AtmosphericPressure) AS MaxPressure,
        AVG(AtmosphericPressure) AS AvgPressure

    INTO #DailyWeather

    FROM gold.FactWeatherObservation

    GROUP BY
        StationKey,
        DateKey,
        LocationKey;


    CREATE UNIQUE CLUSTERED INDEX IX_DailyWeather
    ON #DailyWeather(StationKey, DateKey);


    -- Step 2: Aggregate validated extreme events separately

    SELECT
        f.StationKey,
        f.DateKey,

        SUM(CASE
            WHEN e.event_type_id = 1 THEN 1
            ELSE 0 END) AS ExtremeHeatCount,

        SUM(CASE
            WHEN e.event_type_id = 2 THEN 1
            ELSE 0 END) AS ExtremeColdCount,

        SUM(CASE
            WHEN e.event_type_id = 3 THEN 1
            ELSE 0 END) AS HeavyRainfallCount,

        SUM(CASE
            WHEN e.event_type_id = 4 THEN 1
            ELSE 0 END) AS StrongWindCount

    INTO #DailyEvents

    FROM silver.ExtremeWeatherEvent AS e

    INNER JOIN gold.FactWeatherObservation AS f
        ON e.observation_id = f.Observation_id

    GROUP BY
        f.StationKey,
        f.DateKey;


    CREATE UNIQUE CLUSTERED INDEX IX_DailyEvents
    ON #DailyEvents(StationKey, DateKey);


    -- Step 3: Populate TemperatureMart

    INSERT INTO mart.TemperatureMart
    (
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        ValidCount,
        MissingCount,
        TemperatureSum,
        MinTemperature,
        MaxTemperature,
        AvgTemperature,
        ExtremeHeatCount,
        ExtremeColdCount
    )
    SELECT
        w.StationKey,
        w.DateKey,
        w.LocationKey,
        w.ObservationCount,
        w.TemperatureValid,
        w.ObservationCount - w.TemperatureValid,
        w.TemperatureSum,
        w.MinTemperature,
        w.MaxTemperature,
        w.AvgTemperature,
        COALESCE(e.ExtremeHeatCount, 0),
        COALESCE(e.ExtremeColdCount, 0)

    FROM #DailyWeather AS w

    LEFT JOIN #DailyEvents AS e
        ON w.StationKey = e.StationKey
       AND w.DateKey = e.DateKey;


    -- Step 4: Populate HumidityMart

    INSERT INTO mart.HumidityMart
    (
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        ValidCount,
        MissingCount,
        HumiditySum,
        MinHumidity,
        MaxHumidity,
        AvgHumidity
    )
    SELECT
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        HumidityValid,
        ObservationCount - HumidityValid,
        HumiditySum,
        MinHumidity,
        MaxHumidity,
        AvgHumidity

    FROM #DailyWeather;


    -- Step 5: Populate RainfallMart

    INSERT INTO mart.RainfallMart
    (
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        ValidCount,
        MissingCount,
        TotalRainfall,
        MinRainfall,
        MaxRainfall,
        AvgRainfall,
        HeavyRainfallCount
    )
    SELECT
        w.StationKey,
        w.DateKey,
        w.LocationKey,
        w.ObservationCount,
        w.RainfallValid,
        w.ObservationCount - w.RainfallValid,
        w.TotalRainfall,
        w.MinRainfall,
        w.MaxRainfall,
        w.AvgRainfall,
        COALESCE(e.HeavyRainfallCount, 0)

    FROM #DailyWeather AS w

    LEFT JOIN #DailyEvents AS e
        ON w.StationKey = e.StationKey
       AND w.DateKey = e.DateKey;


    -- Step 6: Populate WindSpeedMart

    INSERT INTO mart.WindSpeedMart
    (
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        ValidCount,
        MissingCount,
        WindSpeedSum,
        MinWindSpeed,
        MaxWindSpeed,
        AvgWindSpeed,
        StrongWindCount
    )
    SELECT
        w.StationKey,
        w.DateKey,
        w.LocationKey,
        w.ObservationCount,
        w.WindSpeedValid,
        w.ObservationCount - w.WindSpeedValid,
        w.WindSpeedSum,
        w.MinWindSpeed,
        w.MaxWindSpeed,
        w.AvgWindSpeed,
        COALESCE(e.StrongWindCount, 0)

    FROM #DailyWeather AS w

    LEFT JOIN #DailyEvents AS e
        ON w.StationKey = e.StationKey
       AND w.DateKey = e.DateKey;


    -- Step 7: Populate PressureMart

    INSERT INTO mart.PressureMart
    (
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        ValidCount,
        MissingCount,
        PressureSum,
        MinPressure,
        MaxPressure,
        AvgPressure
    )
    SELECT
        StationKey,
        DateKey,
        LocationKey,
        ObservationCount,
        PressureValid,
        ObservationCount - PressureValid,
        PressureSum,
        MinPressure,
        MaxPressure,
        AvgPressure

    FROM #DailyWeather;


    -- Step 8: Validate record counts before commit

    DECLARE @ExpectedRows BIGINT;

    SELECT @ExpectedRows = COUNT_BIG(*)
    FROM #DailyWeather;

    IF (SELECT COUNT_BIG(*) FROM mart.TemperatureMart)
        <> @ExpectedRows

    OR (SELECT COUNT_BIG(*) FROM mart.HumidityMart)
        <> @ExpectedRows

    OR (SELECT COUNT_BIG(*) FROM mart.RainfallMart)
        <> @ExpectedRows

    OR (SELECT COUNT_BIG(*) FROM mart.WindSpeedMart)
        <> @ExpectedRows

    OR (SELECT COUNT_BIG(*) FROM mart.PressureMart)
        <> @ExpectedRows

        THROW 50002, 'Data Mart count mismatch.', 1;


    COMMIT TRANSACTION;

    SELECT @ExpectedRows AS DailyWeatherGroups;

    PRINT 'All five Data Marts loaded successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

DROP TABLE IF EXISTS #DailyWeather;
DROP TABLE IF EXISTS #DailyEvents;
GO