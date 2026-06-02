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