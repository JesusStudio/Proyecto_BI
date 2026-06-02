-- ============================================================
-- ACTIVIDAD 5: EXPORTAR DATOS A CSV PARA GOOGLE COLAB o Fuente de Datos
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