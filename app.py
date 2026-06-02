# ============================================================
# Backend/API/main.py
# Proyecto: EcoBI - Dashboard Gestión de Residuos Sólidos
# Descripción: API REST con Flask — servidor central del back-end
#
# RUTAS DISPONIBLES:
#   GET  /                    → health check
#   GET  /test-db             → verifica conexión a SQL Server
#   POST /login               → autenticación del analista
#   POST /upload              → subir CSV/XLSX (Capa 1)
#   GET  /staging-files       → listar archivos en staging (Capa 2)
#   POST /run-etl             → ejecutar pipeline ETL (Capa 3)
#   GET  /dw-stats            → métricas del Data Warehouse (Capa 4)
#   GET  /run-predictions     → ejecutar modelo IA (Capa 5)
#   GET  /semantic-layer      → KPIs y reglas de negocio (Capa 6)
#   POST /dashboard-analytics → datos filtrados para dashboard (Capa 7)
# ============================================================

from flask import Flask, jsonify, request, render_template
from flask_cors import CORS
import sys, os
from werkzeug.utils import secure_filename
from datetime import datetime
import pandas as pd

# ── Rutas de importación ────────────────────────────────────
ruta_backend = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.append(ruta_backend)

from Backend.Clase_BD.conexion_bd import conectar_bd
from Backend.Clase_ML.modelo_residuos import MotorPredictivoResiduos

# ── App Flask ───────────────────────────────────────────────
app = Flask(
    __name__,
    template_folder="Frontend/templates",
    static_folder="Frontend/static"
)

# ── Carpeta temporal para archivos CSV subidos ──────────────
CARPETA_UPLOADS = os.path.join(
    os.path.dirname(__file__),
    'Uploads'
)

CARPETA_UPLOADS = os.path.abspath(CARPETA_UPLOADS)

os.makedirs(CARPETA_UPLOADS, exist_ok=True)

@app.route('/')
def inicio():
    return render_template('capa1.html')

# ============================================================
# VISTAS HTML
# ============================================================

@app.route('/capa1')
def capa1():
    return render_template('capa1.html')

@app.route('/capa2')
def capa2():
    return render_template('capa2.html')

@app.route('/capa3')
def capa3():
    return render_template('capa3.html')

@app.route('/capa4')
def capa4():
    return render_template('capa4.html')

@app.route('/capa5')
def capa5():
    return render_template('capa5.html')

@app.route('/capa6')
def capa6():
    return render_template('capa6.html')

@app.route('/capa7')
def capa7():
    return render_template('capa7.html')


# ============================================================
# TEST DE CONEXIÓN A BASE DE DATOS
# ============================================================
@app.route('/test-db')
def probar_base_datos():
    conexion = conectar_bd()
    if conexion:
        cursor = conexion.cursor()
        cursor.execute("SELECT @@VERSION;")
        version = cursor.fetchone()
        conexion.close()
        return jsonify({"estado": "EXITO", "version_sql": version[0]})
    return jsonify({"estado": "ERROR", "mensaje": "No se pudo conectar a SQL Server."})


# ============================================================
# CAPA 1 — FUENTE DE DATOS: SUBIR ARCHIVO
# ============================================================
@app.route('/upload', methods=['POST'])
def subir_archivo():
    if 'file' not in request.files:
        return jsonify({"estado": "ERROR", "mensaje": "No se detectó ningún archivo."})

    file = request.files['file']
    if file.filename == '':
        return jsonify({"estado": "ERROR", "mensaje": "Nombre de archivo vacío."})

    if file and (file.filename.endswith('.csv') or file.filename.endswith('.xlsx')):
        nombre_seguro = secure_filename(file.filename)
        ruta_guardado = os.path.join(CARPETA_UPLOADS, nombre_seguro)
        file.save(ruta_guardado)
        return jsonify({
            "estado":  "EXITO",
            "mensaje": f"Archivo '{nombre_seguro}' recibido correctamente.",
            "archivo": nombre_seguro
        })

    return jsonify({"estado": "ERROR", "mensaje": "Solo se admiten archivos .csv o .xlsx"})


# ============================================================
# CAPA 1 — DEMO: CARGAR 1000 REGISTROS SIMULADOS
# (usa los datos ya existentes en Fact_Recoleccion)
# ============================================================
@app.route('/load-demo', methods=['POST'])
def cargar_demo():
    try:
        conexion = conectar_bd()
        cursor   = conexion.cursor()
        cursor.execute("SELECT COUNT(*) FROM Fact_Recoleccion")
        total = cursor.fetchone()[0]
        conexion.close()

        if total > 0:
            return jsonify({
                "estado":  "EXITO",
                "mensaje": f"El Data Warehouse ya contiene {total} registros de demostración listos.",
                "total":   total
            })
        return jsonify({"estado": "ERROR", "mensaje": "No hay datos en Fact_Recoleccion. Ejecuta el SQL de la Actividad 3."})
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": str(e)})


# ============================================================
# CAPA 2 — STAGING: LISTAR ARCHIVOS SUBIDOS
# ============================================================
@app.route('/staging-files', methods=['GET'])
def listar_staging():
    try:
        archivos = os.listdir(CARPETA_UPLOADS)
        resultado = []
        for idx, nombre in enumerate(archivos):
            ruta      = os.path.join(CARPETA_UPLOADS, nombre)
            timestamp = os.path.getmtime(ruta)
            fecha     = datetime.fromtimestamp(timestamp).strftime('%d/%m/%Y %H:%M')
            tamanio   = round(os.path.getsize(ruta) / 1024, 1)

            # Contar registros si es CSV
            registros = "N/A"
            try:
                if nombre.endswith('.csv'):
                    df = pd.read_csv(ruta)
                    registros = len(df)
            except Exception:
                pass

            estado = "Esperando ETL"
            if "error" in nombre.lower():
                estado = "Con Errores"

            resultado.append({
                "id":         f"RAW-2026-E{idx + 1:02d}",
                "nombre":     nombre,
                "fecha":      fecha,
                "tamanio":    f"{tamanio} KB",
                "registros":  registros,
                "estado":     estado
            })
        return jsonify({"estado": "EXITO", "archivos": resultado})
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": str(e)})


# ============================================================
# CAPA 3 — ETL: PROCESAR CSV Y CARGAR AL DATA WAREHOUSE
# ============================================================
@app.route('/run-etl', methods=['POST'])
def ejecutar_etl():
    try:
        archivos_csv = [f for f in os.listdir(CARPETA_UPLOADS) if f.endswith('.csv')]
        if not archivos_csv:
            return jsonify({"estado": "ERROR", "mensaje": "No hay archivos CSV en la zona de staging."})

        conexion   = conectar_bd()
        cursor     = conexion.cursor()
        insertados = 0
        errores    = 0

        for nombre in archivos_csv:
            ruta = os.path.join(CARPETA_UPLOADS, nombre)
            # Limpieza básica: eliminar nulos y duplicados
            df = pd.read_csv(ruta).dropna().drop_duplicates()

            for _, fila in df.iterrows():
                try:
                    # ── Resolver ZonaKey ─────────────────────
                    zona_nombre = str(fila.get('NombreZona', 'Zona Norte A')).strip()
                    cursor.execute("SELECT ZonaKey FROM Dim_Zona WHERE NombreZona = ?", (zona_nombre,))
                    res = cursor.fetchone()
                    zona_key = res[0] if res else 1  # default Zona 1

                    # ── Resolver TiempoKey ───────────────────
                    fecha_str = str(fila.get('Fecha', '2026-01-01')).strip()
                    cursor.execute("SELECT TiempoKey FROM Dim_Tiempo WHERE Fecha = ?", (fecha_str,))
                    res = cursor.fetchone()
                    tiempo_key = res[0] if res else 1

                    # ── Resolver CamionKey ───────────────────
                    placa = str(fila.get('Placa', 'ABC-123')).strip()
                    cursor.execute("SELECT CamionKey FROM Dim_Camion WHERE Placa = ?", (placa,))
                    res = cursor.fetchone()
                    camion_key = res[0] if res else 1

                    # ── Resolver ContenedorKey ───────────────
                    cod_cont = str(fila.get('CodigoContenedor', 'CONT-001')).strip()
                    cursor.execute("SELECT ContenedorKey FROM Dim_Contenedor WHERE CodigoContenedor = ?", (cod_cont,))
                    res = cursor.fetchone()
                    cont_key = res[0] if res else 1

                    # ── Resolver TipoResiduoKey ──────────────
                    residuo = str(fila.get('NombreResiduo', 'Residuo Orgánico Domiciliario')).strip()
                    cursor.execute("SELECT TipoResiduoKey FROM Dim_Tipo_Residuo WHERE NombreResiduo = ?", (residuo,))
                    res = cursor.fetchone()
                    residuo_key = res[0] if res else 1

                    # ── Insertar en Fact_Recoleccion ─────────
                    cursor.execute("""
                        INSERT INTO Fact_Recoleccion
                            (ZonaKey, TiempoKey, CamionKey, ContenedorKey, TipoResiduoKey,
                             ToneladasRecolectadas, TiempoRecoleccion, PorcentajeSaturacion,
                             NumeroQuejas, DistanciaKm)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """, (
                        zona_key, tiempo_key, camion_key, cont_key, residuo_key,
                        float(fila.get('ToneladasRecolectadas', 0)),
                        int(fila.get('TiempoRecoleccion', 0)),
                        float(fila.get('PorcentajeSaturacion', 0)),
                        int(fila.get('NumeroQuejas', 0)),
                        float(fila.get('DistanciaKm', 0))
                    ))
                    insertados += 1
                except Exception:
                    errores += 1
                    continue

        conexion.commit()
        conexion.close()
        return jsonify({
            "estado":     "EXITO",
            "mensaje":    f"ETL completado: {insertados} registros insertados, {errores} errores.",
            "insertados": insertados,
            "errores":    errores
        })
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": f"Error crítico en ETL: {str(e)}"})


# ============================================================
# CAPA 4 — DATA WAREHOUSE: ESTADÍSTICAS GENERALES
# ============================================================
@app.route('/dw-stats', methods=['GET'])
def estadisticas_dw():
    try:
        conexion = conectar_bd()
        cursor   = conexion.cursor()

        cursor.execute("SELECT COUNT(*) FROM Fact_Recoleccion")
        total = cursor.fetchone()[0]

        cursor.execute("SELECT SUM(ToneladasRecolectadas) FROM Fact_Recoleccion")
        toneladas = round(float(cursor.fetchone()[0] or 0), 2)

        cursor.execute("SELECT AVG(TiempoRecoleccion) FROM Fact_Recoleccion")
        tiempo_prom = round(float(cursor.fetchone()[0] or 0), 1)

        cursor.execute("SELECT AVG(PorcentajeSaturacion) FROM Fact_Recoleccion")
        saturacion = round(float(cursor.fetchone()[0] or 0), 1)

        cursor.execute("SELECT SUM(NumeroQuejas) FROM Fact_Recoleccion")
        quejas = int(cursor.fetchone()[0] or 0)

        cursor.execute("SELECT AVG(DistanciaKm) FROM Fact_Recoleccion")
        distancia = round(float(cursor.fetchone()[0] or 0), 2)

        # Contar tablas dimensión
        cursor.execute("SELECT COUNT(*) FROM Dim_Zona")
        n_zonas = cursor.fetchone()[0]
        cursor.execute("SELECT COUNT(*) FROM Dim_Camion")
        n_camiones = cursor.fetchone()[0]
        cursor.execute("SELECT COUNT(*) FROM Dim_Contenedor")
        n_contenedores = cursor.fetchone()[0]

        conexion.close()
        return jsonify({
            "estado":             "EXITO",
            "total_registros":    total,
            "total_toneladas":    toneladas,
            "tiempo_promedio":    f"{tiempo_prom} min",
            "saturacion_prom":    f"{saturacion}%",
            "total_quejas":       quejas,
            "distancia_prom":     f"{distancia} km",
            "zonas":              n_zonas,
            "camiones":           n_camiones,
            "contenedores":       n_contenedores
        })
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": str(e)})


# ============================================================
# CAPA 5 — IA PREDICTIVA: EJECUTAR MODELO ML
# ============================================================
@app.route('/run-predictions', methods=['GET'])
def ejecutar_ia():
    try:
        motor     = MotorPredictivoResiduos()
        resultados = motor.ejecutar_predicciones()

        if resultados is None:
            return jsonify({"estado": "ERROR", "mensaje": "No se pudo conectar a la BD para la IA."}), 500

        if "error" in resultados:
            return jsonify({"estado": "ERROR", "mensaje": resultados["error"]})

        return jsonify({
            "estado":                "EXITO",
            "mensaje":               f"Modelo '{motor.algoritmo}' ejecutado correctamente.",
            "total_registros":       resultados["total_registros"],
            "algoritmo":             resultados["algoritmo"],
            "precision_toneladas":   resultados["precision_toneladas"],
            "precision_tiempo":      resultados["precision_tiempo"],
            "precision_saturacion":  resultados["precision_saturacion"],
            "prediccion_toneladas":  resultados["prediccion_toneladas"],
            "prediccion_tiempo":     resultados["prediccion_tiempo"],
            "prediccion_saturacion": resultados["prediccion_saturacion"]
        })
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": f"Error en modelo IA: {str(e)}"})


# ============================================================
# CAPA 6 — SEMÁNTICA: KPIs Y REGLAS DE NEGOCIO
# ============================================================
@app.route('/semantic-layer', methods=['GET'])
def capa_semantica():
    try:
        conexion = conectar_bd()
        cursor   = conexion.cursor()

        # KPI 1: Total toneladas
        cursor.execute("SELECT SUM(ToneladasRecolectadas) FROM Fact_Recoleccion")
        kpi1 = round(float(cursor.fetchone()[0] or 0), 2)

        # KPI 2: Tiempo promedio de recolección
        cursor.execute("SELECT AVG(TiempoRecoleccion) FROM Fact_Recoleccion")
        kpi2 = round(float(cursor.fetchone()[0] or 0), 1)

        # KPI 3: Saturación promedio de contenedores
        cursor.execute("SELECT AVG(PorcentajeSaturacion) FROM Fact_Recoleccion")
        kpi3 = round(float(cursor.fetchone()[0] or 0), 1)

        # KPI 4: Total quejas ciudadanas
        cursor.execute("SELECT SUM(NumeroQuejas) FROM Fact_Recoleccion")
        kpi4 = int(cursor.fetchone()[0] or 0)

        # KPI 5: Distancia promedio recorrida
        cursor.execute("SELECT AVG(DistanciaKm) FROM Fact_Recoleccion")
        kpi5 = round(float(cursor.fetchone()[0] or 0), 2)

        conexion.close()

        # Reglas de negocio (lógica condicional)
        reglas_activas = []
        if kpi2 > 60:
            reglas_activas.append({
                "regla":       "TIEMPO CRÍTICO",
                "descripcion": "Tiempo de recolección supera 60 min — revisar rutas."
            })
        if kpi3 >= 80:
            reglas_activas.append({
                "regla":       "ALERTA DESBORDAMIENTO",
                "descripcion": "Saturación ≥ 80% — despachar camiones adicionales."
            })
        if kpi4 > 5:
            reglas_activas.append({
                "regla":       "REVISIÓN DE RUTA",
                "descripcion": f"Se registraron {kpi4} quejas — inspección de frecuencia requerida."
            })

        return jsonify({
            "estado": "EXITO",
            "kpis": {
                "kpi1_toneladas":   kpi1,
                "kpi2_tiempo":      f"{kpi2} min",
                "kpi3_saturacion":  f"{kpi3}%",
                "kpi4_quejas":      kpi4,
                "kpi5_distancia":   f"{kpi5} km"
            },
            "reglas_activas": reglas_activas
        })
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": str(e)})


# ============================================================
# CAPA 7 — DASHBOARD: DATOS FILTRADOS PARA GRÁFICOS + KPIs
# ============================================================
@app.route('/dashboard-analytics', methods=['POST'])
def dashboard_analytics():
    try:
        filtros   = request.json or {}
        distrito  = filtros.get('distrito', 'TODOS')
        residuo   = filtros.get('residuo', 'TODOS')
        mes       = filtros.get('mes', 'TODOS')

        conexion = conectar_bd()
        cursor   = conexion.cursor()

        # ── Query base con JOINs del Copo de Nieve ───────────
        query = """
            SELECT
                dd.NombreDistrito,
                dz.NombreZona,
                tr.NombreResiduo,
                dt.NombreMes,
                dt.Mes,
                fr.ToneladasRecolectadas,
                fr.TiempoRecoleccion,
                fr.PorcentajeSaturacion,
                fr.NumeroQuejas,
                fr.DistanciaKm
            FROM Fact_Recoleccion fr
            INNER JOIN Dim_Zona         dz ON fr.ZonaKey        = dz.ZonaKey
            INNER JOIN Dim_Distrito     dd ON dz.DistritoKey     = dd.DistritoKey
            INNER JOIN Dim_Tiempo       dt ON fr.TiempoKey       = dt.TiempoKey
            INNER JOIN Dim_Tipo_Residuo tr ON fr.TipoResiduoKey  = tr.TipoResiduoKey
            WHERE 1=1
        """
        params = []
        if distrito != 'TODOS':
            query += " AND dd.NombreDistrito = ?"; params.append(distrito)
        if residuo != 'TODOS':
            query += " AND tr.NombreResiduo = ?"; params.append(residuo)
        if mes != 'TODOS':
            query += " AND dt.Mes = ?"; params.append(int(mes))

        cursor.execute(query, params)
        filas = cursor.fetchall()
        conexion.close()

        if not filas:
            return jsonify({"estado": "EXITO", "total": 0,
                            "distritos": {}, "residuos": {}, "meses": {},
                            "kpis": {}, "tabla": []})

        # ── Agregaciones para gráficos ────────────────────────
        distritos_ton = {}
        residuos_ton  = {}
        meses_ton     = {}
        sum_ton = sum_tiempo = sum_sat = sum_quejas = sum_dist = 0.0
        tabla = []

        for f in filas:
            dist_n, zona_n, res_n, mes_n = str(f[0]), str(f[1]), str(f[2]), str(f[3])
            mes_num = int(f[4])
            ton  = float(f[5] or 0)
            tiem = float(f[6] or 0)
            sat  = float(f[7] or 0)
            que  = int(f[8] or 0)
            dist = float(f[9] or 0)

            distritos_ton[dist_n]         = distritos_ton.get(dist_n, 0) + ton
            residuos_ton[res_n]           = residuos_ton.get(res_n, 0) + ton
            meses_ton[f"Mes {mes_num}"]   = meses_ton.get(f"Mes {mes_num}", 0) + ton

            sum_ton   += ton
            sum_tiempo += tiem
            sum_sat   += sat
            sum_quejas += que
            sum_dist  += dist

            if len(tabla) < 10:
                tabla.append({
                    "zona":    zona_n,
                    "residuo": res_n,
                    "mes":     mes_n,
                    "toneladas": round(ton, 2),
                    "saturacion": round(sat, 1),
                    "estado":  "Crítico" if sat >= 85 else "Normal"
                })

        total  = len(filas)
        return jsonify({
            "estado":    "EXITO",
            "total":     total,
            "distritos": {k: round(v, 2) for k, v in distritos_ton.items()},
            "residuos":  {k: round(v, 2) for k, v in residuos_ton.items()},
            "meses":     {k: round(v, 2) for k, v in sorted(meses_ton.items())},
            "kpis": {
                "total_toneladas":   round(sum_ton, 2),
                "tiempo_prom":       f"{round(sum_tiempo / total, 1)} min",
                "saturacion_prom":   f"{round(sum_sat / total, 1)}%",
                "total_quejas":      sum_quejas,
                "distancia_prom":    f"{round(sum_dist / total, 2)} km"
            },
            "tabla": tabla
        })
    except Exception as e:
        return jsonify({"estado": "ERROR", "mensaje": str(e)})

@app.route('/db-status', methods=['GET'])
def estado_bd():
    try:
        conexion = conectar_bd()

        if conexion:
            cursor = conexion.cursor()

            cursor.execute("SELECT DB_NAME()")
            nombre_bd = cursor.fetchone()[0]

            cursor.execute("SELECT COUNT(*) FROM Fact_Recoleccion")
            total_registros = cursor.fetchone()[0]

            conexion.close()

            return jsonify({
                "estado": "CONECTADO",
                "base_datos": nombre_bd,
                "registros": total_registros
            })

        return jsonify({
            "estado": "DESCONECTADO"
        })

    except Exception as e:
        return jsonify({
            "estado": "ERROR",
            "mensaje": str(e)
        })

# ============================================================
# ARRANCAR EL SERVIDOR
# ============================================================
if __name__ == '__main__':
    print("=" * 55)
    print(" EcoBI API  —  Gestión de Residuos Sólidos")
    print(" Servidor corriendo en: http://localhost:5000")
    print("=" * 55)
    app.run(debug=True, port=5000)

