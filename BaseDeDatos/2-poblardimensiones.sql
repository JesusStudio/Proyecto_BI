-- ============================================================
-- ACTIVIDAD 2: POBLAR DIMENSIONES
-- Orden: Sub-dimensiones primero, luego dimensiones principales
-- ============================================================

USE DW_ResiduosLimaNorte;
GO

-- ============================================================
-- SUB-DIMENSIONES
-- ============================================================

-- Dim_Distrito
INSERT INTO Dim_Distrito (CodigoDistrito, NombreDistrito, Provincia) VALUES
('D001', 'Independencia',        'Lima'),
('D002', 'Los Olivos',           'Lima'),
('D003', 'San Martín de Porres', 'Lima'),
('D004', 'Comas',                'Lima'),
('D005', 'Carabayllo',           'Lima');

-- Dim_TipoCamion
INSERT INTO Dim_TipoCamion (CodigoTipo, DescripcionTipo, CapacidadTonMax) VALUES
('TC01', 'Compactador Pequeño',  4.00),
('TC02', 'Compactador Mediano',  8.00),
('TC03', 'Compactador Grande',  15.00),
('TC04', 'Volquete',            12.00);

-- Dim_TipoContenedor
INSERT INTO Dim_TipoContenedor (CodigoTipoConten, DescripcionConten, VolumenLitros) VALUES
('CTO1', 'Contenedor Urbano 1000L',      1000.00),
('CTO2', 'Contenedor Industrial 2000L',  2000.00),
('CTO3', 'Papelera Pública 50L',           50.00),
('CTO4', 'Contenedor Selectivo 600L',     600.00);

-- Dim_ClaseResiduo
INSERT INTO Dim_ClaseResiduo (CodigoClase, Clase, EsPeligroso) VALUES
('CR01', 'Orgánico',              0),
('CR02', 'Inorgánico Reciclable', 0),
('CR03', 'Peligroso',             1),
('CR04', 'Especial',              1);

-- ============================================================
-- DIMENSIONES PRINCIPALES
-- ============================================================

-- Dim_Zona (DistritoKey 1-5 = D001-D005)
INSERT INTO Dim_Zona (CodigoZona, NombreZona, DistritoKey, Sector, Latitud, Longitud) VALUES
('Z001', 'Zona Norte A', 1, 'Sector Industrial',  -11.9780, -77.0562),
('Z002', 'Zona Norte B', 2, 'Sector Residencial', -11.9650, -77.0720),
('Z003', 'Zona Centro',  3, 'Sector Comercial',   -12.0120, -77.0530),
('Z004', 'Zona Sur A',   4, 'Sector Mixto',        -11.9430, -77.0340),
('Z005', 'Zona Sur B',   5, 'Sector Periférico',  -11.8950, -77.0210);

-- Dim_Camion (TipoCamionKey 1-4)
INSERT INTO Dim_Camion (Placa, TipoCamionKey, AnioFabricacion, Estado) VALUES
('ABC-123', 1, 2018, 'Operativo'),
('DEF-456', 2, 2020, 'Operativo'),
('GHI-789', 2, 2019, 'Operativo'),
('JKL-012', 3, 2021, 'Operativo'),
('MNO-345', 4, 2017, 'Mantenimiento');

-- Dim_Contenedor (TipoContenedorKey 1-4)
INSERT INTO Dim_Contenedor (CodigoContenedor, TipoContenedorKey, UbicacionReferencia, FechaInstalacion) VALUES
('CONT-001', 1, 'Jr. Los Pinos 340',       '2022-01-15'),
('CONT-002', 2, 'Av. Universitaria 1200',  '2021-06-10'),
('CONT-003', 3, 'Mercado Central',         '2023-03-20'),
('CONT-004', 4, 'Parque Norte',            '2022-09-05'),
('CONT-005', 1, 'Av. Tupac Amaru 850',     '2023-07-12');

-- Dim_Tipo_Residuo (ClaseResiduoKey 1-4)
INSERT INTO Dim_Tipo_Residuo (CodigoResiduo, NombreResiduo, ClaseResiduoKey, UnidadMedida) VALUES
('RES001', 'Residuo Orgánico Domiciliario', 1, 'Toneladas'),
('RES002', 'Papel y Cartón',               2, 'Toneladas'),
('RES003', 'Plástico PET',                 2, 'Toneladas'),
('RES004', 'Residuo Hospitalario',         3, 'Kg'),
('RES005', 'Aceite Usado',                 4, 'Litros');

-- ============================================================
-- CALENDARIO AUTOMÁTICO (Dim_Tiempo) - Enero a Abril 2026
-- ============================================================

DECLARE @fecha DATE = '2026-01-01';

WHILE @fecha <= '2026-04-30'
BEGIN
    INSERT INTO Dim_Tiempo (Fecha, Anio, Mes, Dia, NombreMes, Trimestre, DiaSemana, EsFeriado)
    VALUES (
        @fecha,
        YEAR(@fecha),
        MONTH(@fecha),
        DAY(@fecha),
        DATENAME(MONTH, @fecha),
        DATEPART(QUARTER, @fecha),
        DATENAME(WEEKDAY, @fecha),
        CASE WHEN DATEPART(WEEKDAY, @fecha) IN (1, 7) THEN 1 ELSE 0 END
    );
    SET @fecha = DATEADD(DAY, 1, @fecha);
END;

-- Verificar
SELECT 'Dim_Distrito'    AS Tabla, COUNT(*) AS Registros FROM Dim_Distrito    UNION ALL
SELECT 'Dim_TipoCamion'      , COUNT(*) FROM Dim_TipoCamion      UNION ALL
SELECT 'Dim_TipoContenedor'  , COUNT(*) FROM Dim_TipoContenedor  UNION ALL
SELECT 'Dim_ClaseResiduo'    , COUNT(*) FROM Dim_ClaseResiduo    UNION ALL
SELECT 'Dim_Zona'            , COUNT(*) FROM Dim_Zona            UNION ALL
SELECT 'Dim_Camion'          , COUNT(*) FROM Dim_Camion          UNION ALL
SELECT 'Dim_Contenedor'      , COUNT(*) FROM Dim_Contenedor      UNION ALL
SELECT 'Dim_Tipo_Residuo'    , COUNT(*) FROM Dim_Tipo_Residuo    UNION ALL
SELECT 'Dim_Tiempo'          , COUNT(*) FROM Dim_Tiempo;