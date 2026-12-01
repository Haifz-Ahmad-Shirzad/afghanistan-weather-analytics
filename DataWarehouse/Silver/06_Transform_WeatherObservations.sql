-- 9.7.1 Extract, clean and populate staging

USE AfghanistanWeatherDW;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF OBJECT_ID('tempdb..#ObservationStage') IS NULL
    THROW 50001, 'Staging table does not exist.', 1;

IF EXISTS (SELECT 1 FROM #ObservationStage)
    THROW 50002, 'Staging table is not empty.', 1;

BEGIN TRY

    BEGIN TRANSACTION;

    ;WITH ParsedObservations AS
    (
        SELECT
            b.observation_id,
            b.station_id,
            b.condition_id,

            COALESCE(
                TRY_CONVERT(
                    DATETIME2(0),
                    NULLIF(TRIM(b.observation_datetime), ''),
                    120
                ),
                TRY_CONVERT(
                    DATETIME2(0),
                    NULLIF(TRIM(b.observation_datetime), ''),
                    103
                )
            ) AS ParsedDatetime,

            TRY_CONVERT(
                DECIMAL(18,6),
                NULLIF(TRIM(b.temperature), '')
            ) AS ParsedTemperature,

            TRY_CONVERT(
                DECIMAL(18,6),
                NULLIF(TRIM(b.humidity), '')
            ) AS ParsedHumidity,

            TRY_CONVERT(
                DECIMAL(18,6),
                NULLIF(TRIM(b.rainfall), '')
            ) AS ParsedRainfall,

            TRY_CONVERT(
                DECIMAL(18,6),
                NULLIF(TRIM(b.wind_speed), '')
            ) AS ParsedWindSpeed,

            TRY_CONVERT(
                DECIMAL(18,6),
                NULLIF(TRIM(b.atmospheric_pressure), '')
            ) AS ParsedPressure,

            UPPER(TRIM(b.temperature_unit))
                AS ParsedTemperatureUnit,

            s.station_id AS ValidStationID,
            c.condition_id AS ValidConditionID

        FROM bronze.WeatherObservation AS b

        LEFT JOIN silver.WeatherStation AS s
            ON b.station_id = s.station_id

        LEFT JOIN silver.WeatherCondition AS c
            ON b.condition_id = c.condition_id
    ),
    StandardizedObservations AS
    (
        SELECT
            *,

            CASE
                WHEN ParsedTemperatureUnit = 'F'
                THEN ROUND(
                    (ParsedTemperature - 32) * 5.0 / 9.0,
                    2
                )

                WHEN ParsedTemperatureUnit = 'C'
                THEN ROUND(ParsedTemperature, 2)

                ELSE NULL
            END AS TemperatureCelsius

        FROM ParsedObservations
    ),
    ValidatedObservations AS
    (
        SELECT
            *,

            CASE
                WHEN ParsedDatetime IS NULL
                  OR ParsedDatetime < '20210101'
                  OR ParsedDatetime >= '20260101'
                  OR DATEPART(MINUTE, ParsedDatetime) <> 0
                  OR DATEPART(SECOND, ParsedDatetime) <> 0
                THEN 1
                ELSE 0
            END AS TimestampError,

            CASE
                WHEN ValidStationID IS NULL THEN 1
                ELSE 0
            END AS StationError,

            CASE
                WHEN ValidConditionID IS NULL THEN 1
                ELSE 0
            END AS ConditionError

        FROM StandardizedObservations
    )

    INSERT INTO #ObservationStage
    (
        observation_id,
        station_id,
        observation_datetime,
        temperature,
        humidity,
        rainfall,
        wind_speed,
        atmospheric_pressure,
        condition_id,
        temperature_unit,
        InvalidTimestamp,
        InvalidStation,
        InvalidCondition,
        IsRejected
    )
    SELECT
        observation_id,

        ValidStationID,

        CASE
            WHEN TimestampError = 0
            THEN ParsedDatetime
            ELSE NULL
        END,

        CASE
            WHEN TemperatureCelsius BETWEEN -40 AND 55
            THEN TRY_CONVERT(
                DECIMAL(5,2), TemperatureCelsius
            )
            ELSE NULL
        END,

        CASE
            WHEN ParsedHumidity BETWEEN 0 AND 100
            THEN TRY_CONVERT(
                DECIMAL(5,2), ParsedHumidity
            )
            ELSE NULL
        END,

        CASE
            WHEN ParsedRainfall >= 0
            THEN TRY_CONVERT(
                DECIMAL(8,2), ParsedRainfall
            )
            ELSE NULL
        END,

        CASE
            WHEN ParsedWindSpeed >= 0
            THEN TRY_CONVERT(
                DECIMAL(6,2), ParsedWindSpeed
            )
            ELSE NULL
        END,

        CASE
            WHEN ParsedPressure > 0
             AND TRY_CONVERT(
                 DECIMAL(7,2), ParsedPressure
             ) > 0
            THEN TRY_CONVERT(
                DECIMAL(7,2), ParsedPressure
            )
            ELSE NULL
        END,

        ValidConditionID,

        'C',

        TimestampError,
        StationError,
        ConditionError,

        CASE
            WHEN TimestampError = 1
              OR StationError = 1
            THEN 1
            ELSE 0
        END

    FROM ValidatedObservations;

    IF (
        SELECT COUNT_BIG(*)
        FROM #ObservationStage
    ) <> 4386782
        THROW 50003, 'Staging record count mismatch.', 1;

    COMMIT TRANSACTION;

    PRINT 'Observation staging completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- 9.7.3.1 Validate cleaned measurement ranges

SELECT
    COUNT_BIG(*) AS TotalRecords,

    COUNT_BIG(CASE
        WHEN temperature NOT BETWEEN -40 AND 55
        THEN 1 END) AS InvalidTemperature,

    COUNT_BIG(CASE
        WHEN humidity NOT BETWEEN 0 AND 100
        THEN 1 END) AS InvalidHumidity,

    COUNT_BIG(CASE
        WHEN rainfall < 0
        THEN 1 END) AS InvalidRainfall,

    COUNT_BIG(CASE
        WHEN wind_speed < 0
        THEN 1 END) AS InvalidWindSpeed,

    COUNT_BIG(CASE
        WHEN atmospheric_pressure <= 0
        THEN 1 END) AS InvalidPressure,

    COUNT_BIG(CASE
        WHEN temperature_unit <> 'C'
        THEN 1 END) AS InvalidTemperatureUnit

FROM #ObservationStage;
GO

-- 9.7.3.3 Validate temperature units

SELECT
    temperature_unit,
    COUNT_BIG(*) AS TotalRecords
FROM #ObservationStage
GROUP BY temperature_unit;
GO


-- 9.7.4.1 Verify Fahrenheit conversion accuracy

;WITH ConversionValidation AS
(
    SELECT
        b.observation_id,

        TRY_CONVERT(
            DECIMAL(18,6),
            NULLIF(TRIM(b.temperature), '')
        ) AS OriginalFahrenheit,

        TRY_CONVERT(
            DECIMAL(5,2),
            ROUND(
                (
                    TRY_CONVERT(
                        DECIMAL(18,6),
                        NULLIF(TRIM(b.temperature), '')
                    ) - 32
                ) * 5.0 / 9.0,
                2
            )
        ) AS ExpectedCelsius,

        s.temperature AS ActualCelsius,
        s.temperature_unit AS ActualUnit

    FROM bronze.WeatherObservation AS b

    INNER JOIN #ObservationStage AS s
        ON b.observation_id = s.observation_id

    WHERE UPPER(TRIM(b.temperature_unit)) = 'F'
)

SELECT
    COUNT_BIG(*) AS FahrenheitRecords,

    COUNT_BIG(CASE
        WHEN ExpectedCelsius = ActualCelsius
         AND ActualUnit = 'C'
        THEN 1 END) AS CorrectConversions,

    COUNT_BIG(CASE
        WHEN ExpectedCelsius IS NULL
          OR ActualCelsius IS NULL
          OR ExpectedCelsius <> ActualCelsius
          OR ActualUnit <> 'C'
        THEN 1 END) AS ConversionFailures

FROM ConversionValidation;
GO


-- 9.7.5.1 Profile whitespace corrections

SELECT
    v.ColumnName,

    COUNT_BIG(*) AS AffectedValues

FROM bronze.WeatherObservation AS b

CROSS APPLY
(
    VALUES
        ('observation_datetime',
            b.observation_datetime),

        ('temperature',
            b.temperature),

        ('humidity',
            b.humidity),

        ('rainfall',
            b.rainfall),

        ('wind_speed',
            b.wind_speed),

        ('atmospheric_pressure',
            b.atmospheric_pressure),

        ('temperature_unit',
            b.temperature_unit)

) AS v(ColumnName, OriginalValue)

WHERE v.OriginalValue IS NOT NULL

  AND DATALENGTH(v.OriginalValue)
      <> DATALENGTH(TRIM(v.OriginalValue))

GROUP BY v.ColumnName

ORDER BY v.ColumnName;
GO

-- 9.7.5.2 Count observations containing extra spaces

SELECT
    COUNT_BIG(*) AS AffectedObservations
FROM bronze.WeatherObservation
WHERE
    DATALENGTH(observation_datetime)
        <> DATALENGTH(TRIM(observation_datetime))

 OR DATALENGTH(temperature)
        <> DATALENGTH(TRIM(temperature))

 OR DATALENGTH(humidity)
        <> DATALENGTH(TRIM(humidity))

 OR DATALENGTH(rainfall)
        <> DATALENGTH(TRIM(rainfall))

 OR DATALENGTH(wind_speed)
        <> DATALENGTH(TRIM(wind_speed))

 OR DATALENGTH(atmospheric_pressure)
        <> DATALENGTH(TRIM(atmospheric_pressure))

 OR DATALENGTH(temperature_unit)
        <> DATALENGTH(TRIM(temperature_unit));
GO


-- 9.7.6.1 Create temporary audit staging

USE AfghanistanWeatherDW;
GO

DROP TABLE IF EXISTS #ObservationAuditStage;

CREATE TABLE #ObservationAuditStage
(
    source_table NVARCHAR(128) NOT NULL,

    source_record_id BIGINT NOT NULL,

    column_name NVARCHAR(128) NOT NULL,

    issue_type NVARCHAR(100) NOT NULL,

    original_value NVARCHAR(500) NULL,

    cleaned_value NVARCHAR(500) NULL,

    action_taken NVARCHAR(50) NOT NULL,

    PRIMARY KEY CLUSTERED
    (
        source_record_id,
        column_name,
        issue_type
    )
);
GO


-- 9.7.6.2 Validate audit staging structure

SELECT
    CASE
        WHEN OBJECT_ID(
            'tempdb..#ObservationAuditStage'
        ) IS NOT NULL
        THEN 'PASS'
        ELSE 'FAIL'
    END AS AuditStagingStatus;

SELECT
    COUNT(*) AS TotalColumns
FROM tempdb.sys.columns
WHERE object_id =
    OBJECT_ID('tempdb..#ObservationAuditStage');

SELECT
    COUNT_BIG(*) AS ExistingAuditRecords
FROM #ObservationAuditStage;

SELECT
    COUNT_BIG(*) AS ObservationStagingRecords
FROM #ObservationStage;
GO

-- 9.7.7.1 Audit missing measurements

USE AfghanistanWeatherDW;
GO

INSERT INTO #ObservationAuditStage
(
    source_table,
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken
)
SELECT
    'WeatherObservation',
    b.observation_id,
    v.ColumnName,
    'MissingMeasurement',
    v.OriginalValue,
    v.CleanedValue,
    'PreservedNULL'

FROM bronze.WeatherObservation AS b

INNER JOIN #ObservationStage AS s
    ON b.observation_id = s.observation_id

CROSS APPLY
(
    VALUES
    (
        'temperature',
        b.temperature,
        CONVERT(NVARCHAR(500), s.temperature)
    ),
    (
        'humidity',
        b.humidity,
        CONVERT(NVARCHAR(500), s.humidity)
    ),
    (
        'rainfall',
        b.rainfall,
        CONVERT(NVARCHAR(500), s.rainfall)
    ),
    (
        'wind_speed',
        b.wind_speed,
        CONVERT(NVARCHAR(500), s.wind_speed)
    ),
    (
        'atmospheric_pressure',
        b.atmospheric_pressure,
        CONVERT(NVARCHAR(500), s.atmospheric_pressure)
    )

) AS v(ColumnName, OriginalValue, CleanedValue)

WHERE NULLIF(TRIM(v.OriginalValue), '') IS NULL

  AND v.CleanedValue IS NULL

  AND NOT EXISTS
  (
      SELECT 1
      FROM #ObservationAuditStage AS a
      WHERE a.source_record_id = b.observation_id
        AND a.column_name = v.ColumnName
        AND a.issue_type = 'MissingMeasurement'
  );

PRINT CONCAT(
    'Missing measurement audit records inserted: ',
    @@ROWCOUNT
);
GO

-- 9.7.7.2 Validate missing measurement audit records

SELECT
    column_name,
    issue_type,
    action_taken,
    COUNT_BIG(*) AS AuditRecords

FROM #ObservationAuditStage

WHERE issue_type = 'MissingMeasurement'

GROUP BY
    column_name,
    issue_type,
    action_taken

ORDER BY column_name;
GO


-- 9.7.8.1 Audit invalid numeric values

USE AfghanistanWeatherDW;
GO

INSERT INTO #ObservationAuditStage
(
    source_table,
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken
)
SELECT
    'WeatherObservation',
    b.observation_id,
    v.ColumnName,
    'InvalidNumeric',
    v.OriginalValue,
    v.CleanedValue,
    'ConvertedToNULL'

FROM bronze.WeatherObservation AS b

INNER JOIN #ObservationStage AS s
    ON b.observation_id = s.observation_id

CROSS APPLY
(
    VALUES
    (
        'temperature',
        b.temperature,
        CONVERT(NVARCHAR(500), s.temperature)
    ),
    (
        'humidity',
        b.humidity,
        CONVERT(NVARCHAR(500), s.humidity)
    ),
    (
        'rainfall',
        b.rainfall,
        CONVERT(NVARCHAR(500), s.rainfall)
    ),
    (
        'wind_speed',
        b.wind_speed,
        CONVERT(NVARCHAR(500), s.wind_speed)
    ),
    (
        'atmospheric_pressure',
        b.atmospheric_pressure,
        CONVERT(NVARCHAR(500), s.atmospheric_pressure)
    )

) AS v(ColumnName, OriginalValue, CleanedValue)

WHERE NULLIF(TRIM(v.OriginalValue), '') IS NOT NULL

  AND TRY_CONVERT(
      DECIMAL(18,6),
      NULLIF(TRIM(v.OriginalValue), '')
  ) IS NULL

  AND v.CleanedValue IS NULL

  AND NOT EXISTS
  (
      SELECT 1
      FROM #ObservationAuditStage AS a
      WHERE a.source_record_id = b.observation_id
        AND a.column_name = v.ColumnName
        AND a.issue_type = 'InvalidNumeric'
  );

PRINT CONCAT(
    'Invalid numeric audit records inserted: ',
    @@ROWCOUNT
);
GO


-- 9.7.8.2 Validate invalid numeric audit distribution

SELECT
    column_name,
    issue_type,
    action_taken,
    COUNT_BIG(*) AS AuditRecords
FROM #ObservationAuditStage
WHERE issue_type = 'InvalidNumeric'
GROUP BY
    column_name,
    issue_type,
    action_taken
ORDER BY column_name;
GO

-- 9.7.8.3 Validate invalid numeric audit integrity

SELECT
    COUNT_BIG(*) AS TotalAuditRecords,

    COUNT_BIG(CASE
        WHEN NULLIF(TRIM(original_value), '') IS NULL
          OR TRY_CONVERT(
              DECIMAL(18,6),
              NULLIF(TRIM(original_value), '')
          ) IS NOT NULL
        THEN 1 END) AS InvalidOriginalValues,

    COUNT_BIG(CASE
        WHEN cleaned_value IS NOT NULL
        THEN 1 END) AS InvalidCleanedValues,

    COUNT_BIG(CASE
        WHEN action_taken <> 'ConvertedToNULL'
        THEN 1 END) AS InvalidActions

FROM #ObservationAuditStage

WHERE issue_type = 'InvalidNumeric';
GO



-- 9.7.9.1 Audit invalid measurement ranges

USE AfghanistanWeatherDW;
GO

INSERT INTO #ObservationAuditStage
(
    source_table,
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken
)
SELECT
    'WeatherObservation',
    b.observation_id,
    v.ColumnName,
    'InvalidRange',
    v.OriginalValue,
    v.CleanedValue,
    'ConvertedToNULL'

FROM bronze.WeatherObservation AS b

INNER JOIN #ObservationStage AS s
    ON b.observation_id = s.observation_id

CROSS APPLY
(
    VALUES
    (
        'temperature',
        b.temperature,
        CONVERT(NVARCHAR(500), s.temperature)
    ),
    (
        'humidity',
        b.humidity,
        CONVERT(NVARCHAR(500), s.humidity)
    ),
    (
        'rainfall',
        b.rainfall,
        CONVERT(NVARCHAR(500), s.rainfall)
    ),
    (
        'wind_speed',
        b.wind_speed,
        CONVERT(NVARCHAR(500), s.wind_speed)
    ),
    (
        'atmospheric_pressure',
        b.atmospheric_pressure,
        CONVERT(NVARCHAR(500), s.atmospheric_pressure)
    )

) AS v(ColumnName, OriginalValue, CleanedValue)

CROSS APPLY
(
    SELECT TRY_CONVERT(
        DECIMAL(18,6),
        NULLIF(TRIM(v.OriginalValue), '')
    ) AS NumericValue

) AS p

CROSS APPLY
(
    SELECT
        CASE
            WHEN v.ColumnName = 'temperature'
             AND UPPER(TRIM(b.temperature_unit)) = 'F'
            THEN ROUND(
                (p.NumericValue - 32) * 5.0 / 9.0,
                2
            )

            WHEN v.ColumnName = 'temperature'
             AND UPPER(TRIM(b.temperature_unit)) = 'C'
            THEN ROUND(p.NumericValue, 2)

            WHEN v.ColumnName = 'temperature'
            THEN NULL

            ELSE p.NumericValue

        END AS StandardizedValue

) AS n

WHERE p.NumericValue IS NOT NULL

  AND v.CleanedValue IS NULL

  AND
  (
      (v.ColumnName = 'temperature'
       AND n.StandardizedValue NOT BETWEEN -40 AND 55)

      OR

      (v.ColumnName = 'humidity'
       AND n.StandardizedValue NOT BETWEEN 0 AND 100)

      OR

      (v.ColumnName = 'rainfall'
       AND n.StandardizedValue < 0)

      OR

      (v.ColumnName = 'wind_speed'
       AND n.StandardizedValue < 0)

      OR

      (v.ColumnName = 'atmospheric_pressure'
       AND n.StandardizedValue <= 0)
  )

  AND NOT EXISTS
  (
      SELECT 1
      FROM #ObservationAuditStage AS a
      WHERE a.source_record_id = b.observation_id
        AND a.column_name = v.ColumnName
        AND a.issue_type = 'InvalidRange'
  );

PRINT CONCAT(
    'Invalid range audit records inserted: ',
    @@ROWCOUNT
);
GO

-- 9.7.9.2 Validate invalid range audit distribution

SELECT
    column_name,
    issue_type,
    action_taken,
    COUNT_BIG(*) AS AuditRecords

FROM #ObservationAuditStage

WHERE issue_type = 'InvalidRange'

GROUP BY
    column_name,
    issue_type,
    action_taken

ORDER BY column_name;
GO


-- 9.7.9.3 Validate invalid range audit integrity

SELECT
    COUNT_BIG(*) AS TotalAuditRecords,

    COUNT_BIG(CASE
        WHEN TRY_CONVERT(
            DECIMAL(18,6),
            NULLIF(TRIM(original_value), '')
        ) IS NULL
        THEN 1 END) AS NonNumericOriginalValues,

    COUNT_BIG(CASE
        WHEN cleaned_value IS NOT NULL
        THEN 1 END) AS InvalidCleanedValues,

    COUNT_BIG(CASE
        WHEN action_taken <> 'ConvertedToNULL'
        THEN 1 END) AS InvalidActions

FROM #ObservationAuditStage

WHERE issue_type = 'InvalidRange';
GO


-- 9.7.10.1 Audit Fahrenheit conversions

USE AfghanistanWeatherDW;
GO

INSERT INTO #ObservationAuditStage
(
    source_table,
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken
)
SELECT
    'WeatherObservation',
    b.observation_id,
    'temperature',
    'MixedTemperatureUnit',
    CONCAT(b.temperature, ' F'),
    CONCAT(s.temperature, ' C'),
    'ConvertedToCelsius'

FROM bronze.WeatherObservation AS b

INNER JOIN #ObservationStage AS s
    ON b.observation_id = s.observation_id

WHERE UPPER(TRIM(b.temperature_unit)) = 'F'

  AND s.temperature_unit = 'C'

  AND s.temperature IS NOT NULL

  AND NOT EXISTS
  (
      SELECT 1
      FROM #ObservationAuditStage AS a
      WHERE a.source_record_id = b.observation_id
        AND a.column_name = 'temperature'
        AND a.issue_type = 'MixedTemperatureUnit'
  );

PRINT CONCAT(
    'Fahrenheit conversion audit records inserted: ',
    @@ROWCOUNT
);
GO


-- 9.7.10.2 Inspect conversion audit samples

SELECT TOP (10)
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken

FROM #ObservationAuditStage

WHERE issue_type = 'MixedTemperatureUnit'

ORDER BY source_record_id;
GO


-- 9.7.10.3 Validate conversion audit integrity

SELECT
    COUNT_BIG(*) AS TotalAuditRecords,

    COUNT_BIG(CASE
        WHEN a.original_value IS NULL
          OR b.observation_id IS NULL
          OR ISNULL(UPPER(TRIM(b.temperature_unit)), '') <> 'F'
          OR a.original_value <> CONCAT(b.temperature, ' F')
        THEN 1 END) AS InvalidOriginalValues,

    COUNT_BIG(CASE
        WHEN a.cleaned_value IS NULL
          OR s.observation_id IS NULL
          OR s.temperature IS NULL
          OR s.temperature_unit <> 'C'
          OR a.cleaned_value <> CONCAT(s.temperature, ' C')
        THEN 1 END) AS InvalidCleanedValues,

    COUNT_BIG(CASE
        WHEN a.action_taken <> 'ConvertedToCelsius'
        THEN 1 END) AS InvalidActions

FROM #ObservationAuditStage AS a

LEFT JOIN bronze.WeatherObservation AS b
    ON a.source_record_id = b.observation_id

LEFT JOIN #ObservationStage AS s
    ON a.source_record_id = s.observation_id

WHERE a.issue_type = 'MixedTemperatureUnit';
GO



-- 9.7.11.1 Audit alternative datetime formats

USE AfghanistanWeatherDW;
GO

INSERT INTO #ObservationAuditStage
(
    source_table,
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken
)
SELECT
    'WeatherObservation',
    b.observation_id,
    'observation_datetime',
    'DifferentDateFormat',
    b.observation_datetime,
    CONVERT(NVARCHAR(19), s.observation_datetime, 120),
    'Standardized'

FROM bronze.WeatherObservation AS b

INNER JOIN #ObservationStage AS s
    ON b.observation_id = s.observation_id

WHERE TRY_CONVERT(
    DATETIME2(0),
    NULLIF(TRIM(b.observation_datetime), ''),
    120
) IS NULL

AND TRY_CONVERT(
    DATETIME2(0),
    NULLIF(TRIM(b.observation_datetime), ''),
    103
) IS NOT NULL

AND s.observation_datetime IS NOT NULL

AND s.InvalidTimestamp = 0

AND NOT EXISTS
(
    SELECT 1
    FROM #ObservationAuditStage AS a
    WHERE a.source_record_id = b.observation_id
      AND a.column_name = 'observation_datetime'
      AND a.issue_type = 'DifferentDateFormat'
);

PRINT CONCAT(
    'Datetime format audit records inserted: ',
    @@ROWCOUNT
);
GO


-- 9.7.11.2 Inspect datetime audit samples

SELECT TOP (10)
    source_record_id,
    column_name,
    issue_type,
    original_value,
    cleaned_value,
    action_taken

FROM #ObservationAuditStage

WHERE issue_type = 'DifferentDateFormat'

ORDER BY source_record_id;
GO

-- 9.7.16.1 Validate audit distribution

SELECT
    issue_type,
    action_taken,
    COUNT_BIG(*) AS AuditRecords
FROM #ObservationAuditStage
GROUP BY
    issue_type,
    action_taken
ORDER BY issue_type;
GO


-- 9.7.16.3 Validate audit action distribution

SELECT
    action_taken,
    COUNT_BIG(*) AS TotalRecords,

    CAST(
        COUNT_BIG(*) * 100.0 /
        NULLIF(
            SUM(COUNT_BIG(*)) OVER (),
            0
        )
        AS DECIMAL(6,2)
    ) AS Percentage

FROM #ObservationAuditStage

GROUP BY action_taken

ORDER BY TotalRecords DESC;
GO
