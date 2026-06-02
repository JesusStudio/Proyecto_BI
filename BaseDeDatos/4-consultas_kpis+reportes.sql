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