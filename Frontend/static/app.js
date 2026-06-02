// ============================================================
// js/app.js — EcoBI Frontend
// Lógica de todas las capas: llamadas API + renderizado
// ============================================================

const API = 'http://127.0.0.1:5000';
// ── Helpers ─────────────────────────────────────────────────

function $(id) { return document.getElementById(id); }

function showMsg(elId, msg, tipo = 'info') {
  const el = $(elId);
  if (!el) return;
  const colores = { ok: '#22c55e', error: '#ef4444', info: '#34d399', warn: '#f59e0b' };
  el.style.color = colores[tipo] || colores.info;
  el.textContent = msg;
}

function addLog(boxId, msg, tipo = 'info') {
  const box = $(boxId);
  if (!box) return;
  const d = new Date();
  const ts = `${d.getHours().toString().padStart(2,'0')}:${d.getMinutes().toString().padStart(2,'0')}:${d.getSeconds().toString().padStart(2,'0')}`;
  const line = document.createElement('div');
  line.className = `log-line log-${tipo}`;
  line.textContent = `[${ts}] ${msg}`;
  box.appendChild(line);
  box.scrollTop = box.scrollHeight;
}

function setSidebarToggle() {
  const btn  = $('toggle-sidebar');
  const side = document.querySelector('.sidebar');
  if (!btn || !side) return;
  btn.addEventListener('click', () => {
    side.classList.toggle('hidden');
    const mc = document.querySelector('.main-content');
    if (mc) mc.classList.toggle('full');
  });
}

// ── COLORES para Chart.js ────────────────────────────────────
const COLORS = {
  green:  'rgba(34,197,94,1)',
  greenA: 'rgba(34,197,94,0.25)',
  cyan:   'rgba(52,211,153,1)',
  cyanA:  'rgba(52,211,153,0.2)',
  amber:  'rgba(245,158,11,1)',
  amberA: 'rgba(245,158,11,0.2)',
  red:    'rgba(239,68,68,1)',
  redA:   'rgba(239,68,68,0.2)',
  purple: 'rgba(167,139,250,1)',
  purpleA:'rgba(167,139,250,0.2)',
  bg:     '#111714',
  border: '#243029',
  text:   '#7a9982'
};

const CHART_DEFAULTS = {
  responsive: true,
  maintainAspectRatio: true,
  plugins: {
    legend: { labels: { color: COLORS.text, font: { family: "'Space Mono'", size: 10 }, boxWidth: 10 } }
  },
  scales: {
    x: { ticks: { color: COLORS.text, font: { family: "'Space Mono'", size: 10 } }, grid: { color: COLORS.border } },
    y: { ticks: { color: COLORS.text, font: { family: "'Space Mono'", size: 10 } }, grid: { color: COLORS.border } }
  }
};

// ============================================================
// CAPA 1 — FUENTES DE DATOS
// ============================================================
function initCapa1() {
  setSidebarToggle();
  verificarConexionBD();
  const fileInput = $('file-upload');
  const demoBtn   = $('btn-demo');
  if (!fileInput) return;

  fileInput.addEventListener('change', async () => {
    const file = fileInput.files[0];
    if (!file) return;
    showMsg('upload-msg', `Subiendo "${file.name}"…`, 'info');

    const form = new FormData();
    form.append('file', file);

    try {
      const res  = await fetch(`${API}/upload`, { method: 'POST', body: form });
      const data = await res.json();
      if (data.estado === 'EXITO') {
        showMsg('upload-msg', '✓ ' + data.mensaje, 'ok');
        // Mostrar preview CSV
        if (file.name.endsWith('.csv')) previewCSV(file);
      } else {
        showMsg('upload-msg', '✗ ' + data.mensaje, 'error');
      }
    } catch {
      showMsg('upload-msg', '✗ Error al conectar con el servidor.', 'error');
    }
  });

  if (demoBtn) {
    demoBtn.addEventListener('click', async () => {
      demoBtn.disabled = true;
      demoBtn.textContent = 'Cargando…';
      try {
        const res  = await fetch(`${API}/load-demo`, { method: 'POST' });
        const data = await res.json();
        showMsg('upload-msg', data.estado === 'EXITO' ? '✓ ' + data.mensaje : '✗ ' + data.mensaje,
                data.estado === 'EXITO' ? 'ok' : 'error');
      } catch {
        showMsg('upload-msg', '✗ Error al conectar.', 'error');
      }
      demoBtn.disabled = false;
      demoBtn.textContent = '⬛ Cargar Demo (1000 registros)';
    });
  }
}

function previewCSV(file) {
  const reader = new FileReader();
  reader.onload = (e) => {
    const lines = e.target.result.split('\n').slice(0, 6);
    const headers = lines[0].split(',');
    const container = $('preview-container');
    const table     = $('preview-table');
    if (!container || !table) return;

    table.innerHTML = `
      <thead><tr>${headers.map(h => `<th>${h.trim()}</th>`).join('')}</tr></thead>
      <tbody>${lines.slice(1).map(row =>
        `<tr>${row.split(',').map(c => `<td>${c.trim()}</td>`).join('')}</tr>`
      ).join('')}</tbody>
    `;
    container.style.display = 'block';
  };
  reader.readAsText(file);
}

async function verificarConexionBD() {

    try {

        const res = await fetch(`${API}/db-status`);
        const data = await res.json();

        const estado = document.getElementById('db-estado');
        const nombre = document.getElementById('db-nombre');
        const registros = document.getElementById('db-registros');

        if (data.estado === 'CONECTADO') {

            estado.className = 'badge badge-green';
            estado.textContent = '● Conectado';

            nombre.textContent =
                `Base de datos: ${data.base_datos}`;

            registros.textContent =
                `Fact_Recoleccion: ${data.registros.toLocaleString()} registros`;

        } else {

            estado.className = 'badge badge-red';
            estado.textContent = '● Desconectado';

            nombre.textContent =
                'No se pudo conectar a SQL Server';
        }

    } catch (error) {

        document.getElementById('db-estado').className =
            'badge badge-red';

        document.getElementById('db-estado').textContent =
            '● Error';

        document.getElementById('db-nombre').textContent =
            'Servidor no disponible';
    }
}
// ============================================================
// CAPA 2 — STAGING
// ============================================================
async function initCapa2() {
  setSidebarToggle();
  const tbody = $('staging-tbody');
  if (!tbody) return;

  try {
    const res  = await fetch(`${API}/staging-files`);
    const data = await res.json();

    if (data.estado === 'EXITO' && data.archivos.length > 0) {
      tbody.innerHTML = data.archivos.map(a => `
        <tr>
          <td>${a.id}</td>
          <td>${a.nombre}</td>
          <td>${a.fecha}</td>
          <td>${a.tamanio}</td>
          <td>${a.registros}</td>
          <td><span class="badge ${a.estado === 'Esperando ETL' ? 'badge-amber' : 'badge-red'}">${a.estado}</span></td>
        </tr>
      `).join('');
    } else {
      tbody.innerHTML = `
        <tr><td colspan="6" style="text-align:center;padding:30px;color:var(--text-muted)">
          <i class="fa-solid fa-triangle-exclamation" style="margin-right:8px"></i>
          No hay archivos en Staging. Sube uno en la Capa 1 o usa el botón Demo.
        </td></tr>`;
    }
  } catch {
    tbody.innerHTML = `<tr><td colspan="6" style="color:var(--red);padding:20px">✗ Error al conectar con el servidor.</td></tr>`;
  }
}

// ============================================================
// CAPA 3 — ETL
// ============================================================
function initCapa3() {
  setSidebarToggle();
  const btn = $('btn-iniciar-etl');
  if (!btn) return;

  btn.addEventListener('click', async () => {
    btn.disabled = true;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> Procesando…';

    // Animar pipeline
    const steps = document.querySelectorAll('.pipeline-step');
    const bar   = $('progress-bar');
    addLog('etl-log', 'Iniciando pipeline ETL…', 'info');

    // Paso 1: Extracción
    if (steps[0]) steps[0].classList.add('active');
    addLog('etl-log', 'Extrayendo archivos CSV del área de Staging…', 'info');
    if (bar) bar.style.width = '30%';
    await sleep(700);

    // Paso 2: Transformación
    if (steps[0]) { steps[0].classList.remove('active'); steps[0].classList.add('done'); }
    if (steps[1]) steps[1].classList.add('active');
    addLog('etl-log', 'Limpiando nulos y duplicados…', 'info');
    if (bar) bar.style.width = '65%';
    await sleep(700);

    try {
      const res  = await fetch(`${API}/run-etl`, { method: 'POST' });
      const data = await res.json();

      if (steps[1]) { steps[1].classList.remove('active'); steps[1].classList.add('done'); }
      if (steps[2]) steps[2].classList.add('active');
      if (bar) bar.style.width = '100%';

      if (data.estado === 'EXITO') {
        addLog('etl-log', '✓ Transformación completada.', 'ok');
        addLog('etl-log', `✓ CARGA: ${data.insertados} registros insertados en Fact_Recoleccion.`, 'ok');
        if (data.errores > 0) addLog('etl-log', `⚠ ${data.errores} filas con error ignoradas.`, 'err');
        if (steps[2]) steps[2].classList.add('done');
        showMsg('etl-status', '✓ ' + data.mensaje, 'ok');
      } else {
        addLog('etl-log', '✗ ' + data.mensaje, 'err');
        if (steps[2]) steps[2].classList.add('error');
      }
    } catch {
      addLog('etl-log', '✗ Error al conectar con el servidor.', 'err');
    }

    btn.disabled = false;
    btn.innerHTML = '<i class="fa-solid fa-play"></i> Ejecutar Pipeline ETL';
  });
}

function sleep(ms) { return new Promise(r => setTimeout(r, ms)); }

// ============================================================
// CAPA 4 — DATA WAREHOUSE
// ============================================================
async function initCapa4() {
  setSidebarToggle();
  const contenedor = $('dw-stats-container');
  if (!contenedor) return;

  try {
    const res  = await fetch(`${API}/dw-stats`);
    const data = await res.json();

    if (data.estado === 'EXITO') {
      $('dw-total').textContent    = data.total_registros.toLocaleString();
      $('dw-toneladas').textContent = data.total_toneladas.toLocaleString();
      $('dw-tiempo').textContent   = data.tiempo_promedio;
      $('dw-saturacion').textContent = data.saturacion_prom;
      $('dw-quejas').textContent   = data.total_quejas.toLocaleString();
      $('dw-distancia').textContent = data.distancia_prom;
    }
  } catch (e) {
    contenedor.innerHTML = `<p style="color:var(--red)">✗ Error al conectar con el servidor.</p>`;
  }
}

// ============================================================
// CAPA 5 — IA PREDICTIVA
// ============================================================
function initCapa5() {
  setSidebarToggle();
  const btn = $('btn-predecir');
  if (!btn) return;

  btn.addEventListener('click', async () => {
    btn.disabled = true;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> Entrenando…';
    showMsg('pred-status', 'Ejecutando modelos de ML…', 'info');

    try {
      const res  = await fetch(`${API}/run-predictions`);
      const data = await res.json();

      if (data.estado === 'EXITO') {
        showMsg('pred-status', `✓ ${data.algoritmo} — ${data.total_registros} registros procesados.`, 'ok');

        // Actualizar precisiones
        const p = data;
        setText('prec-toneladas',  p.precision_toneladas  || '--');
        setText('prec-tiempo',     p.precision_tiempo     || '--');
        setText('prec-saturacion', p.precision_saturacion || '--');

        renderPredChart1(p.prediccion_toneladas);
        renderPredChart2(p.prediccion_tiempo);
        renderPredChart3(p.prediccion_saturacion);

        $('pred-results').style.display = 'block';
      } else {
        showMsg('pred-status', '✗ ' + data.mensaje, 'error');
      }
    } catch {
      showMsg('pred-status', '✗ No se pudo conectar con el servidor.', 'error');
    }

    btn.disabled = false;
    btn.innerHTML = '<i class="fa-solid fa-brain"></i> Entrenar y Predecir';
  });
}

function setText(id, val) { const el = $(id); if (el) el.textContent = val; }

function renderPredChart1(data) {
  const ctx = $('chart-pred1');
  if (!ctx || !data) return;
  if (ctx._chart) ctx._chart.destroy();
  const hist = data.historico || [];
  const proj = data.proyeccion || [];
  const labels = [...hist.map(d => d.mes), ...proj.map(d => d.mes)];
  const valHist = hist.map(d => d.valor);
  const valProj = new Array(hist.length).fill(null).concat(proj.map(d => d.valor));
  ctx._chart = new Chart(ctx, {
    type: 'line',
    data: {
      labels,
      datasets: [
        { label: 'Histórico', data: valHist, borderColor: COLORS.green, backgroundColor: COLORS.greenA, tension: .3, fill: true, pointRadius: 3 },
        { label: 'Proyección', data: valProj, borderColor: COLORS.amber, backgroundColor: COLORS.amberA, tension: .3, fill: true, borderDash: [5,4], pointRadius: 4 }
      ]
    },
    options: { ...CHART_DEFAULTS, plugins: { ...CHART_DEFAULTS.plugins, title: { display: false } } }
  });
}

function renderPredChart2(data) {
  const ctx = $('chart-pred2');
  if (!ctx || !data) return;
  if (ctx._chart) ctx._chart.destroy();
  const hist = data.historico || [];
  const proj = data.proyeccion || [];
  const labels = [...hist.map(d => d.mes), ...proj.map(d => d.mes)];
  const valHist = hist.map(d => d.valor);
  const valProj = new Array(hist.length).fill(null).concat(proj.map(d => d.valor));
  ctx._chart = new Chart(ctx, {
    type: 'bar',
    data: {
      labels,
      datasets: [
        { label: 'Histórico (min)', data: valHist, backgroundColor: COLORS.cyanA, borderColor: COLORS.cyan, borderWidth: 1 },
        { label: 'Proyección (min)', data: valProj, backgroundColor: COLORS.purpleA, borderColor: COLORS.purple, borderWidth: 1 }
      ]
    },
    options: CHART_DEFAULTS
  });
}

function renderPredChart3(data) {
  const ctx = $('chart-pred3');
  if (!ctx || !data) return;
  if (ctx._chart) ctx._chart.destroy();
  const hist = data.historico || [];
  const proj = data.proyeccion || [];
  const labels = [...hist.map(d => d.mes), ...proj.map(d => d.mes)];
  const valHist = hist.map(d => d.valor);
  const valProj = new Array(hist.length).fill(null).concat(proj.map(d => d.valor));
  // Color rojo si hay alerta en alguna proyección
  const hayAlerta = proj.some(d => d.alerta);
  ctx._chart = new Chart(ctx, {
    type: 'line',
    data: {
      labels,
      datasets: [
        { label: 'Histórico (%)', data: valHist, borderColor: COLORS.green, backgroundColor: COLORS.greenA, tension: .3, fill: true },
        { label: 'Proyección (%)', data: valProj, borderColor: hayAlerta ? COLORS.red : COLORS.amber,
          backgroundColor: hayAlerta ? COLORS.redA : COLORS.amberA, tension: .3, fill: true, borderDash: [5,4] }
      ]
    },
    options: {
      ...CHART_DEFAULTS,
      plugins: {
        ...CHART_DEFAULTS.plugins,
        annotation: hayAlerta ? {
          annotations: { line1: { type: 'line', yMin: 85, yMax: 85, borderColor: COLORS.red, borderWidth: 1, borderDash: [4,4] } }
        } : {}
      }
    }
  });
}

// ============================================================
// CAPA 6 — SEMÁNTICA
// ============================================================
async function initCapa6() {
  setSidebarToggle();
  const kpiBox   = $('sem-kpis');
  const reglaBox = $('sem-reglas');
  if (!kpiBox) return;

  try {
    const res  = await fetch(`${API}/semantic-layer`);
    const data = await res.json();

    if (data.estado === 'EXITO') {
      const k = data.kpis;
      setText('sem-kpi1', k.kpi1_toneladas + ' t');
      setText('sem-kpi2', k.kpi2_tiempo);
      setText('sem-kpi3', k.kpi3_saturacion);
      setText('sem-kpi4', k.kpi4_quejas);
      setText('sem-kpi5', k.kpi5_distancia);

      if (reglaBox && data.reglas_activas.length > 0) {
        reglaBox.innerHTML = data.reglas_activas.map(r => `
          <div class="rule-row">
            <span class="rule-code">${r.regla}</span>
            <span class="rule-desc">${r.descripcion}</span>
          </div>
        `).join('');
      } else if (reglaBox) {
        reglaBox.innerHTML = `<p style="color:var(--text-muted);font-size:12px;padding:10px">✓ Sin alertas activas en este momento.</p>`;
      }
    }
  } catch {
    if (kpiBox) kpiBox.innerHTML = `<p style="color:var(--red)">✗ Error al conectar.</p>`;
  }
}

// ============================================================
// CAPA 7 — DASHBOARD
// ============================================================
let charts7 = {};

async function initCapa7() {
  setSidebarToggle();
  await cargarDashboard();

  const btnFiltrar = $('btn-filtrar');
  if (btnFiltrar) {
    btnFiltrar.addEventListener('click', cargarDashboard);
  }
}

async function cargarDashboard() {
  const distrito = $('filtro-distrito')?.value || 'TODOS';
  const residuo  = $('filtro-residuo')?.value  || 'TODOS';
  const mes      = $('filtro-mes')?.value      || 'TODOS';

  try {
    const res  = await fetch(`${API}/dashboard-analytics`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ distrito, residuo, mes })
    });
    const data = await res.json();

    if (data.estado === 'EXITO') {
      // KPIs
      setText('db-toneladas',  data.kpis.total_toneladas + ' t');
      setText('db-tiempo',     data.kpis.tiempo_prom);
      setText('db-saturacion', data.kpis.saturacion_prom);
      setText('db-quejas',     data.kpis.total_quejas);
      setText('db-distancia',  data.kpis.distancia_prom);
      setText('db-total',      data.total + ' registros');

      renderBar('chart-distritos', 'Toneladas por Distrito', data.distritos, COLORS.green, COLORS.greenA);
      renderBar('chart-residuos',  'Toneladas por Tipo Residuo', data.residuos, COLORS.cyan, COLORS.cyanA);
      renderLine('chart-meses',   'Toneladas por Mes', data.meses, COLORS.amber, COLORS.amberA);

      renderTabla7(data.tabla);
    }
  } catch (e) {
    console.error('Error dashboard:', e);
  }
}

function renderBar(canvasId, label, objData, color, colorA) {
  const ctx = $(canvasId);
  if (!ctx) return;
  if (charts7[canvasId]) charts7[canvasId].destroy();
  const labels = Object.keys(objData);
  const values = Object.values(objData);
  charts7[canvasId] = new Chart(ctx, {
    type: 'bar',
    data: { labels, datasets: [{ label, data: values, backgroundColor: colorA, borderColor: color, borderWidth: 1 }] },
    options: CHART_DEFAULTS
  });
}

function renderLine(canvasId, label, objData, color, colorA) {
  const ctx = $(canvasId);
  if (!ctx) return;
  if (charts7[canvasId]) charts7[canvasId].destroy();
  const labels = Object.keys(objData);
  const values = Object.values(objData);
  charts7[canvasId] = new Chart(ctx, {
    type: 'line',
    data: { labels, datasets: [{ label, data: values, borderColor: color, backgroundColor: colorA, tension: .35, fill: true, pointRadius: 4 }] },
    options: CHART_DEFAULTS
  });
}

function renderTabla7(filas) {
  const tbody = $('tabla-dashboard');
  if (!tbody) return;
  if (!filas || filas.length === 0) {
    tbody.innerHTML = `<tr><td colspan="6" style="text-align:center;color:var(--text-muted);padding:20px">Sin datos para los filtros seleccionados.</td></tr>`;
    return;
  }
  tbody.innerHTML = filas.map(f => `
    <tr>
      <td>${f.zona}</td>
      <td>${f.residuo}</td>
      <td>${f.mes}</td>
      <td>${f.toneladas} t</td>
      <td>${f.saturacion}%</td>
      <td><span class="badge ${f.estado === 'Crítico' ? 'badge-red' : 'badge-green'}">${f.estado}</span></td>
    </tr>
  `).join('');
}

// ============================================================
// AUTO-INIT según la página actual
// ============================================================
document.addEventListener('DOMContentLoaded', () => {
    const page = window.location.pathname.split('/').pop();
    if (page === '' || page === 'capa1') initCapa1();
    if (page === 'capa2') initCapa2();
    if (page === 'capa3') initCapa3();
    if (page === 'capa4') initCapa4();
    if (page === 'capa5') initCapa5();
    if (page === 'capa6') initCapa6();
    if (page === 'capa7') initCapa7();
});