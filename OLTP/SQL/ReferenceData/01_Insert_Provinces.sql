USE AfghanistanWeatherOLTP;
GO

SET IDENTITY_INSERT dbo.Province ON;

INSERT INTO dbo.Province
    (province_id, province_name)
VALUES
    (1,  N'Badakhshan'),
    (2,  N'Badghis'),
    (3,  N'Baghlan'),
    (4,  N'Balkh'),
    (5,  N'Bamyan'),
    (6,  N'Daykundi'),
    (7,  N'Farah'),
    (8,  N'Faryab'),
    (9,  N'Ghazni'),
    (10, N'Ghor'),
    (11, N'Helmand'),
    (12, N'Herat'),
    (13, N'Jawzjan'),
    (14, N'Kabul'),
    (15, N'Kandahar'),
    (16, N'Kapisa'),
    (17, N'Khost'),
    (18, N'Kunar'),
    (19, N'Kunduz'),
    (20, N'Laghman'),
    (21, N'Logar'),
    (22, N'Nangarhar'),
    (23, N'Nimroz'),
    (24, N'Nuristan'),
    (25, N'Paktia'),
    (26, N'Paktika'),
    (27, N'Panjshir'),
    (28, N'Parwan'),
    (29, N'Samangan'),
    (30, N'Sar-e Pol'),
    (31, N'Takhar'),
    (32, N'Uruzgan'),
    (33, N'Wardak'),
    (34, N'Zabul');

SET IDENTITY_INSERT dbo.Province OFF;
GO




SELECT *
FROM dbo.Province
ORDER BY province_id;