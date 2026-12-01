USE AfghanistanWeatherDW;
GO

IF SCHEMA_ID('mart') IS NULL
    EXEC('CREATE SCHEMA mart AUTHORIZATION dbo;');
GO

SELECT
    schema_id,
    name AS SchemaName
FROM sys.schemas
WHERE name IN
(
    'bronze',
    'silver',
    'gold',
    'mart'
)
ORDER BY name;
GO