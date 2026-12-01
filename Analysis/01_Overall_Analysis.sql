USE AfghanistanWeatherDW;
GO

SELECT
    d.YearNumber AS [Year],

    SUM(t.ObservationCount) AS TotalObservations,

    CAST(SUM(t.TemperatureSum)
        / NULLIF(SUM(t.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgTemperature,

    CAST(SUM(h.HumiditySum)
        / NULLIF(SUM(h.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgHumidity,

    SUM(r.TotalRainfall) AS TotalStationRainfall,

    CAST(SUM(w.WindSpeedSum)
        / NULLIF(SUM(w.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgWindSpeed,

    CAST(SUM(p.PressureSum)
        / NULLIF(SUM(p.ValidCount), 0)
        AS DECIMAL(10,2)) AS AvgPressure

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

JOIN gold.DimDate AS d
    ON t.DateKey = d.DateKey

GROUP BY d.YearNumber

ORDER BY d.YearNumber;
GO