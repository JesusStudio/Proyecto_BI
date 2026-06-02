# ============================================================
# Backend/Clase_BD/conexion_bd.py
# Proyecto: EcoBI - Dashboard Gestión de Residuos Sólidos
# Descripción: Módulo de conexión a SQL Server
# ============================================================

# Librería para conectar Python con SQL Server
import pyodbc

# Parámetros de configuración de la base de datos
DB_CONFIG = {
    'server':           'localhost\SQLEXPRESS',      # Servidor SQL Server
    'database':         'DW_ResiduosLimaNorte',      # Base de datos destino
    'driver':           '{ODBC Driver 17 for SQL Server}', # Driver ODBC utilizado
    'trusted_connection': 'yes'   # Autenticación integrada de Windows
}

def conectar_bd():
    """
    Establece y retorna la conexión con SQL Server.
    Retorna el objeto conexión si tiene éxito, o None si falla.
    """
    try:
        # Construcción de la cadena de conexión
        cadena = (
            f"DRIVER={DB_CONFIG['driver']};"
            f"SERVER={DB_CONFIG['server']};"
            f"DATABASE={DB_CONFIG['database']};"
            f"Trusted_Connection={DB_CONFIG['trusted_connection']};"
        )

        # Apertura de la conexión con SQL Server
        conexion = pyodbc.connect(cadena)

        # Retorna la conexión activa
        return conexion

    except Exception as e:
        # Muestra el error si la conexión falla
        print(f"[ERROR] No se pudo conectar a la Base de Datos: {e}")

        # Retorna None para indicar fallo de conexión
        return None