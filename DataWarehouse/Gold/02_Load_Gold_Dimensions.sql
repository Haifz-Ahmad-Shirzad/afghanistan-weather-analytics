USE AfghanistanWeatherDW;
GO

SET LANGUAGE us_english;
GO

;WITH CalendarDates AS
(
    SELECT CAST('20210101' AS DATE) AS CalendarDate

    UNION ALL

    SELECT DATEADD(DAY, 1, CalendarDate)

    FROM CalendarDates

    WHERE CalendarDate < '20251231'
)

INSERT INTO gold.DimDate
(
    DateKey,
    FullDate,
    DayNumber,
    MonthNumber,
    MonthName,
    QuarterNumber,
    YearNumber,
    SeasonName
)

SELECT
    CONVERT(INT, CONVERT(CHAR(8), CalendarDate, 112)),
    CalendarDate,
    DAY(CalendarDate),
    MONTH(CalendarDate),
    DATENAME(MONTH, CalendarDate),
    DATEPART(QUARTER, CalendarDate),
    YEAR(CalendarDate),

    CASE
        WHEN MONTH(CalendarDate) IN (12, 1, 2)
            THEN 'Winter'

        WHEN MONTH(CalendarDate) IN (3, 4, 5)
            THEN 'Spring'

        WHEN MONTH(CalendarDate) IN (6, 7, 8)
            THEN 'Summer'

        ELSE 'Autumn'
    END

FROM CalendarDates

OPTION (MAXRECURSION 0);
GO


INSERT INTO gold.DimWeatherStation
(
    StationID,
    StationName,
    Latitude,
    Longitude,
    Elevation
)

SELECT
    station_id,
    station_name,
    latitude,
    longitude,
    elevation

FROM silver.WeatherStation;
GO

INSERT INTO gold.DimLocation
(
    DistrictID,
    DistrictName,
    Province_id,
    Province_name
)

SELECT
    d.district_id,
    d.district_name,
    p.province_id,
    p.province_name

FROM silver.District AS d

INNER JOIN silver.Province AS p
    ON d.province_id = p.province_id;
GO


SET IDENTITY_INSERT gold.DimWeatherCondition ON;

INSERT INTO gold.DimWeatherCondition
(
    WeatherConditionKey,
    Condition_id,
    Condition_name,
    Description
)
VALUES
(
    0,
    0,
    'Unknown',
    'Missing or invalid source weather condition'
);

SET IDENTITY_INSERT gold.DimWeatherCondition OFF;
GO


INSERT INTO gold.DimWeatherCondition
(
    Condition_id,
    Condition_name,
    Description
)

SELECT
    condition_id,
    condition_name,
    description

FROM silver.WeatherCondition;
GO


SELECT 'DimDate' AS TableName,
       COUNT_BIG(*) AS TotalRecords
FROM gold.DimDate

UNION ALL

SELECT 'DimTime', COUNT_BIG(*)
FROM gold.DimTime

UNION ALL

SELECT 'DimWeatherStation', COUNT_BIG(*)
FROM gold.DimWeatherStation

UNION ALL

SELECT 'DimLocation', COUNT_BIG(*)
FROM gold.DimLocation

UNION ALL

SELECT 'DimWeatherCondition', COUNT_BIG(*)
FROM gold.DimWeatherCondition;
GO


SELECT
    YearNumber,
    COUNT(*) AS TotalDays

FROM gold.DimDate

GROUP BY YearNumber

ORDER BY YearNumber;
GO


SELECT
    COUNT(DISTINCT Province_id) AS TotalProvinces,
    COUNT(DISTINCT DistrictID) AS TotalDistricts

FROM gold.DimLocation;
GO


SELECT *
FROM gold.DimWeatherCondition

ORDER BY WeatherConditionKey;
GO
