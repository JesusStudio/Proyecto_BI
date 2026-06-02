-- ===========================================================
--  ACTIVIDAD 1 — Crear Data Warehouse (Modelo Copo de Nieve)
-- ===========================================================
 -- ============================================================
-- ACTIVIDAD 1: CREAR DATA WAREHOUSE EN SQL SERVER
-- Proyecto: Dashboard Ejecutivo - Gestión de Residuos Sólidos
-- Esquema: Copo de Nieve (Snowflake)
-- ============================================================

-- PASO 1: Crear la base de datos
CREATE DATABASE DW_ResiduosLimaNorte;
GO

USE DW_ResiduosLimaNorte;
GO

-- ============================================================
-- PASO 2: SUB-DIMENSIONES (se crean PRIMERO en Copo de Nieve)
-- ============================================================

-- Sub-dimensión de Distrito (padre de Dim_Zona)
CREATE TABLE Dim_Distrito (
    DistritoKey    INT IDENTITY(1,1) PRIMARY KEY,
    CodigoDistrito VARCHAR(10),
    NombreDistrito VARCHAR(100),
    Provincia      VARCHAR(50)
);

-- Sub-dimensión de Tipo de Camión (padre de Dim_Camion)
CREATE TABLE Dim_TipoCamion (
    TipoCamionKey   INT IDENTITY(1,1) PRIMARY KEY,
    CodigoTipo      VARCHAR(10),
    DescripcionTipo VARCHAR(50),
    CapacidadTonMax DECIMAL(6,2)
);

-- Sub-dimensión de Tipo de Contenedor (padre de Dim_Contenedor)
CREATE TABLE Dim_TipoContenedor (
    TipoContenedorKey INT IDENTITY(1,1) PRIMARY KEY,
    CodigoTipoConten  VARCHAR(10),
    DescripcionConten VARCHAR(60),
    VolumenLitros     DECIMAL(8,2)
);

-- Sub-dimensión de Clase de Residuo (padre de Dim_Tipo_Residuo)
CREATE TABLE Dim_ClaseResiduo (
    ClaseResiduoKey INT IDENTITY(1,1) PRIMARY KEY,
    CodigoClase     VARCHAR(10),
    Clase           VARCHAR(50),
    EsPeligroso     BIT
);

-- ============================================================
-- PASO 3: DIMENSIONES PRINCIPALES (referencian sub-dimensiones)
-- ============================================================

-- Dim_Zona → referencia Dim_Distrito
CREATE TABLE Dim_Zona (
    ZonaKey     INT IDENTITY(1,1) PRIMARY KEY,
    CodigoZona  VARCHAR(10),
    NombreZona  VARCHAR(100),
    DistritoKey INT,
    Sector      VARCHAR(50),
    Latitud     DECIMAL(9,6),
    Longitud    DECIMAL(9,6),
    FOREIGN KEY (DistritoKey) REFERENCES Dim_Distrito(DistritoKey)
);

-- Dim_Tiempo (dimensión calendario)
CREATE TABLE Dim_Tiempo (
    TiempoKey  INT IDENTITY(1,1) PRIMARY KEY,
    Fecha      DATE,
    Anio       INT,
    Mes        INT,
    Dia        INT,
    NombreMes  VARCHAR(20),
    Trimestre  INT,
    DiaSemana  VARCHAR(20),
    EsFeriado  BIT
);

-- Dim_Camion → referencia Dim_TipoCamion
CREATE TABLE Dim_Camion (
    CamionKey       INT IDENTITY(1,1) PRIMARY KEY,
    Placa           VARCHAR(10),
    TipoCamionKey   INT,
    AnioFabricacion INT,
    Estado          VARCHAR(20),
    FOREIGN KEY (TipoCamionKey) REFERENCES Dim_TipoCamion(TipoCamionKey)
);

-- Dim_Contenedor → referencia Dim_TipoContenedor
CREATE TABLE Dim_Contenedor (
    ContenedorKey       INT IDENTITY(1,1) PRIMARY KEY,
    CodigoContenedor    VARCHAR(15),
    TipoContenedorKey   INT,
    UbicacionReferencia VARCHAR(100),
    FechaInstalacion    DATE,
    FOREIGN KEY (TipoContenedorKey) REFERENCES Dim_TipoContenedor(TipoContenedorKey)
);

-- Dim_Tipo_Residuo → referencia Dim_ClaseResiduo
CREATE TABLE Dim_Tipo_Residuo (
    TipoResiduoKey  INT IDENTITY(1,1) PRIMARY KEY,
    CodigoResiduo   VARCHAR(10),
    NombreResiduo   VARCHAR(80),
    ClaseResiduoKey INT,
    UnidadMedida    VARCHAR(20),
    FOREIGN KEY (ClaseResiduoKey) REFERENCES Dim_ClaseResiduo(ClaseResiduoKey)
);

-- ============================================================
-- PASO 4: TABLA HECHO (referencia todas las dimensiones)
-- ============================================================

CREATE TABLE Fact_Recoleccion (
    RecoleccionKey        INT IDENTITY(1,1) PRIMARY KEY,

    -- Foreign Keys (Copo de Nieve)
    ZonaKey               INT,
    TiempoKey             INT,
    CamionKey             INT,
    ContenedorKey         INT,
    TipoResiduoKey        INT,

    -- Métricas / KPIs
    ToneladasRecolectadas DECIMAL(8,3),   -- KPI 1
    TiempoRecoleccion     INT,            -- KPI 2 (minutos)
    PorcentajeSaturacion  DECIMAL(5,2),   -- KPI 3 (%)
    NumeroQuejas          INT,            -- KPI 4
    DistanciaKm           DECIMAL(7,2),   -- KPI 5

    -- Restricciones de integridad referencial
    FOREIGN KEY (ZonaKey)        REFERENCES Dim_Zona(ZonaKey),
    FOREIGN KEY (TiempoKey)      REFERENCES Dim_Tiempo(TiempoKey),
    FOREIGN KEY (CamionKey)      REFERENCES Dim_Camion(CamionKey),
    FOREIGN KEY (ContenedorKey)  REFERENCES Dim_Contenedor(ContenedorKey),
    FOREIGN KEY (TipoResiduoKey) REFERENCES Dim_Tipo_Residuo(TipoResiduoKey)
);

-- Verificar tablas creadas
SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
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
-- ============================================================
-- ACTIVIDAD 3: GENERAR 1000 REGISTROS SIMULADOS
-- Poblar Fact_Recoleccion con datos aleatorios realistas
-- ============================================================

USE DW_ResiduosLimaNorte;
GO

DECLARE @i INT = 1;

WHILE @i <= 1000
BEGIN
    INSERT INTO Fact_Recoleccion (
        ZonaKey,
        TiempoKey,
        CamionKey,
        ContenedorKey,
        TipoResiduoKey,
        ToneladasRecolectadas,
        TiempoRecoleccion,
        PorcentajeSaturacion,
        NumeroQuejas,
        DistanciaKm
    )
    VALUES (
        FLOOR(RAND() * 5) + 1,                              -- ZonaKey: 1-5
        FLOOR(RAND() * 120) + 1,                            -- TiempoKey: 1-120 (días del calendario)
        FLOOR(RAND() * 5) + 1,                              -- CamionKey: 1-5
        FLOOR(RAND() * 5) + 1,                              -- ContenedorKey: 1-5
        FLOOR(RAND() * 5) + 1,                              -- TipoResiduoKey: 1-5
        CAST(RAND() * 12 + 0.5  AS DECIMAL(8,3)),           -- Toneladas: 0.5 - 12.5
        FLOOR(RAND() * 60) + 15,                            -- Tiempo recolección: 15-75 min
        CAST(RAND() * 50 + 30   AS DECIMAL(5,2)),           -- Saturación: 30% - 80%
        FLOOR(RAND() * 8),                                  -- Quejas: 0-7
        CAST(RAND() * 25 + 2    AS DECIMAL(7,2))            -- Distancia: 2-27 km
    );

    SET @i = @i + 1;
END;

-- Verificar registros insertados
SELECT COUNT(*) AS TotalRegistros FROM Fact_Recoleccion;

SELECT TOP 10
    RecoleccionKey,
    ZonaKey,
    TiempoKey,
    CamionKey,
    ToneladasRecolectadas,
    TiempoRecoleccion,
    PorcentajeSaturacion,
    NumeroQuejas,
    DistanciaKm
FROM Fact_Recoleccion;
-- ============================================================
-- ACTIVIDAD 4: CONSULTAS SQL PARA REPORTES
-- KPIs + Reportes analíticos con JOINs del Copo de Nieve
-- ============================================================

USE DW_ResiduosLimaNorte;
GO

-- ============================================================
-- KPIs INDIVIDUALES
-- ============================================================

-- KPI 1: Total de Toneladas Recolectadas
SELECT SUM(ToneladasRecolectadas) AS TotalToneladas
FROM Fact_Recoleccion;

-- KPI 2: Tiempo Promedio de Recolección (minutos)
SELECT AVG(TiempoRecoleccion) AS TiempoPromedio_Min
FROM Fact_Recoleccion;

-- KPI 3: Saturación Promedio de Contenedores (%)
SELECT AVG(PorcentajeSaturacion) AS SaturacionPromedio_Pct
FROM Fact_Recoleccion;

-- KPI 4: Total de Quejas Ciudadanas
SELECT SUM(NumeroQuejas) AS TotalQuejas
FROM Fact_Recoleccion;

-- KPI 5: Distancia Promedio Recorrida (km)
SELECT AVG(DistanciaKm) AS DistanciaPromedio_Km
FROM Fact_Recoleccion;

-- ============================================================
-- REPORTE 1: Resumen de todos los KPIs en una sola consulta
-- ============================================================
SELECT
    SUM(ToneladasRecolectadas)  AS TotalToneladas,
    AVG(TiempoRecoleccion)      AS TiempoPromedio_Min,
    AVG(PorcentajeSaturacion)   AS SaturacionPromedio_Pct,
    SUM(NumeroQuejas)           AS TotalQuejas,
    AVG(DistanciaKm)            AS DistanciaPromedio_Km,
    COUNT(RecoleccionKey)       AS TotalRecolecciones
FROM Fact_Recoleccion;

-- ============================================================
-- REPORTE 2: Toneladas por Zona y Mes (JOIN doble)
-- ============================================================
SELECT
    dz.NombreZona,
    dt.NombreMes,
    dt.Anio,
    dt.Trimestre,
    SUM(fr.ToneladasRecolectadas) AS TotalToneladas,
    AVG(fr.PorcentajeSaturacion)  AS SaturacionProm,
    SUM(fr.NumeroQuejas)          AS TotalQuejas,
    COUNT(fr.RecoleccionKey)      AS NumViajes
FROM Fact_Recoleccion fr
    INNER JOIN Dim_Zona   dz ON fr.ZonaKey   = dz.ZonaKey
    INNER JOIN Dim_Tiempo dt ON fr.TiempoKey = dt.TiempoKey
GROUP BY dz.NombreZona, dt.NombreMes, dt.Anio, dt.Trimestre, dt.Mes
ORDER BY dt.Anio, dt.Mes, TotalToneladas DESC;

-- ============================================================
-- REPORTE 3: Rendimiento por Tipo de Camión (Copo de Nieve: 2 JOINs)
-- ============================================================
SELECT
    tc.DescripcionTipo              AS TipoCamion,
    dc.Placa,
    COUNT(fr.RecoleccionKey)        AS NumViajes,
    SUM(fr.ToneladasRecolectadas)   AS TotalToneladas,
    AVG(fr.DistanciaKm)             AS DistanciaPromedio,
    AVG(fr.TiempoRecoleccion)       AS TiempoPromedio,
    SUM(fr.NumeroQuejas)            AS TotalQuejas
FROM Fact_Recoleccion fr
    INNER JOIN Dim_Camion     dc ON fr.CamionKey     = dc.CamionKey
    INNER JOIN Dim_TipoCamion tc ON dc.TipoCamionKey = tc.TipoCamionKey
GROUP BY tc.DescripcionTipo, dc.Placa
ORDER BY TotalToneladas DESC;

-- ============================================================
-- REPORTE 4: Residuos por Clase (Copo de Nieve: sub-dimensión)
-- ============================================================
SELECT
    cr.Clase                        AS ClaseResiduo,
    CASE cr.EsPeligroso WHEN 1 THEN 'SI' ELSE 'NO' END AS EsPeligroso,
    tr.NombreResiduo,
    COUNT(fr.RecoleccionKey)        AS NumRecolecciones,
    SUM(fr.ToneladasRecolectadas)   AS TotalToneladas,
    AVG(fr.PorcentajeSaturacion)    AS SaturacionProm,
    SUM(fr.NumeroQuejas)            AS TotalQuejas
FROM Fact_Recoleccion fr
    INNER JOIN Dim_Tipo_Residuo tr ON fr.TipoResiduoKey  = tr.TipoResiduoKey
    INNER JOIN Dim_ClaseResiduo cr ON tr.ClaseResiduoKey = cr.ClaseResiduoKey
GROUP BY cr.Clase, cr.EsPeligroso, tr.NombreResiduo
ORDER BY TotalToneladas DESC;

-- ============================================================
-- REPORTE 5: Análisis por Zona con Distrito (Copo de Nieve)
-- ============================================================
SELECT
    dd.NombreDistrito,
    dz.NombreZona,
    dz.Sector,
    COUNT(fr.RecoleccionKey)        AS NumRecolecciones,
    SUM(fr.ToneladasRecolectadas)   AS TotalToneladas,
    AVG(fr.PorcentajeSaturacion)    AS SaturacionProm,
    AVG(fr.DistanciaKm)             AS DistanciaPromedio,
    SUM(fr.NumeroQuejas)            AS TotalQuejas
FROM Fact_Recoleccion fr
    INNER JOIN Dim_Zona     dz ON fr.ZonaKey    = dz.ZonaKey
    INNER JOIN Dim_Distrito dd ON dz.DistritoKey = dd.DistritoKey
GROUP BY dd.NombreDistrito, dz.NombreZona, dz.Sector
ORDER BY TotalToneladas DESC;

-- ============================================================
-- REPORTE 6: Contenedores más saturados
-- ============================================================
SELECT
    tc.DescripcionConten            AS TipoContenedor,
    dc.CodigoContenedor,
    dc.UbicacionReferencia,
    COUNT(fr.RecoleccionKey)        AS NumRecolecciones,
    AVG(fr.PorcentajeSaturacion)    AS SaturacionPromedio,
    SUM(fr.ToneladasRecolectadas)   AS TotalToneladas
FROM Fact_Recoleccion fr
    INNER JOIN Dim_Contenedor     dc ON fr.ContenedorKey      = dc.ContenedorKey
    INNER JOIN Dim_TipoContenedor tc ON dc.TipoContenedorKey  = tc.TipoContenedorKey
GROUP BY tc.DescripcionConten, dc.CodigoContenedor, dc.UbicacionReferencia
ORDER BY SaturacionPromedio DESC;
-- ============================================================
-- ACTIVIDAD 5: EXPORTAR DATOS A CSV PARA GOOGLE COLAB
-- ============================================================
-- Instrucciones en SSMS:
--   1. Ejecutar la consulta de abajo
--   2. Clic derecho en el panel de resultados
--   3. Seleccionar "Save Results As..."
--   4. Nombre del archivo: fact_recoleccion.csv
--   5. Tipo: CSV (separado por comas)
--   6. Subir a Google Drive
-- ============================================================

USE DW_ResiduosLimaNorte;
GO

SELECT
    fr.RecoleccionKey,
    fr.TiempoKey,

    -- Zona + Distrito (Copo de Nieve)
    dz.CodigoZona,
    dz.NombreZona,
    dz.Sector,
    dd.NombreDistrito,

    -- Tiempo
    dt.Fecha,
    dt.Anio,
    dt.Mes,
    dt.NombreMes,
    dt.Trimestre,
    dt.DiaSemana,
    dt.EsFeriado,

    -- Camión + Tipo (Copo de Nieve)
    dc.Placa                AS PlacaCamion,
    tc.DescripcionTipo      AS TipoCamion,
    tc.CapacidadTonMax,
    dc.Estado               AS EstadoCamion,

    -- Contenedor + Tipo (Copo de Nieve)
    dco.CodigoContenedor,
    dco.UbicacionReferencia,
    tco.DescripcionConten   AS TipoContenedor,
    tco.VolumenLitros,

    -- Tipo Residuo + Clase (Copo de Nieve)
    tr.NombreResiduo,
    tr.UnidadMedida,
    cr.Clase                AS ClaseResiduo,
    cr.EsPeligroso,

    -- Métricas / KPIs
    fr.ToneladasRecolectadas,
    fr.TiempoRecoleccion,
    fr.PorcentajeSaturacion,
    fr.NumeroQuejas,
    fr.DistanciaKm

FROM Fact_Recoleccion fr
    INNER JOIN Dim_Zona           dz  ON fr.ZonaKey         = dz.ZonaKey
    INNER JOIN Dim_Distrito       dd  ON dz.DistritoKey      = dd.DistritoKey
    INNER JOIN Dim_Tiempo         dt  ON fr.TiempoKey        = dt.TiempoKey
    INNER JOIN Dim_Camion         dc  ON fr.CamionKey        = dc.CamionKey
    INNER JOIN Dim_TipoCamion     tc  ON dc.TipoCamionKey    = tc.TipoCamionKey
    INNER JOIN Dim_Contenedor     dco ON fr.ContenedorKey    = dco.ContenedorKey
    INNER JOIN Dim_TipoContenedor tco ON dco.TipoContenedorKey = tco.TipoContenedorKey
    INNER JOIN Dim_Tipo_Residuo   tr  ON fr.TipoResiduoKey   = tr.TipoResiduoKey
    INNER JOIN Dim_ClaseResiduo   cr  ON tr.ClaseResiduoKey  = cr.ClaseResiduoKey

ORDER BY fr.RecoleccionKey;