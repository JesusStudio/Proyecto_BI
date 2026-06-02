 # ============================================================
# Backend/Clase_BD/conexion_bd.py
# Proyecto: EcoBI - Dashboard Gestión de Residuos Sólidos
# Descripción: Módulo de conexión a SQL Server
# ============================================================

import pyodbc

# Configuración de conexión a SQL Server
# Cambia 'server' si tu instancia tiene otro nombre en SSMS
DB_CONFIG = {
    'server':           'localhost\SQLEXPRESS',
    'database':         'DW_ResiduosLimaNorte',
    'driver':           '{ODBC Driver 17 for SQL Server}',
    'trusted_connection': 'yes'   # Autenticación Windows (sin usuario/contraseña)
}

def conectar_bd():
    """
    Establece y retorna la conexión con SQL Server.
    Retorna el objeto conexión si tiene éxito, o None si falla.
    """
    try:
        cadena = (
            f"DRIVER={DB_CONFIG['driver']};"
            f"SERVER={DB_CONFIG['server']};"
            f"DATABASE={DB_CONFIG['database']};"
            f"Trusted_Connection={DB_CONFIG['trusted_connection']};"
        )
        conexion = pyodbc.connect(cadena)
        return conexion
    except Exception as e:
        print(f"[ERROR] No se pudo conectar a la Base de Datos: {e}")
        return None