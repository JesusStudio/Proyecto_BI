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