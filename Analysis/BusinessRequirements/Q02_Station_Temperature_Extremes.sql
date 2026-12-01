--Q2.1 — Ten stations with the highest recorded temperatures

SELECT TOP (10)
    s.StationID,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    MAX(t.MaxTemperature) AS HighestTemperature

FROM mart.TemperatureMart t
JOIN gold.DimWeatherStation s
    ON t.StationKey = s.StationKey
JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey

GROUP BY
    s.StationID,
    s.StationName,
    l.Province_name,
    l.DistrictName

ORDER BY HighestTemperature DESC, s.StationID;

-- Q2.2 — Ten stations with the lowest recorded temperatures

SELECT TOP (10)
    s.StationID,
    s.StationName,
    l.Province_name AS Province,
    l.DistrictName AS District,
    MIN(t.MinTemperature) AS LowestTemperature

FROM mart.TemperatureMart t
JOIN gold.DimWeatherStation s
    ON t.StationKey = s.StationKey
JOIN gold.DimLocation l
    ON t.LocationKey = l.LocationKey

GROUP BY
    s.StationID,
    s.StationName,
    l.Province_name,
    l.DistrictName

ORDER BY LowestTemperature ASC, s.StationID;

-- 