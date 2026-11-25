// PROYECTO INTEGRADOR · Prueba de rendimiento controlada con k6
// Solo se ejecuta contra el despliegue propio en Render (plan gratis: 0.1 CPU, 512 MB),
// con pocos usuarios virtuales para no afectar servicios de terceros.
//
//   docker run --rm -i -e BASE_URL=<api_url de terraform output> grafana/k6:0.54.0 run - < rendimiento/k6-admin-proyectos.js
//
// Escenario: un usuario abre la lista de proyectos, consulta uno y sus tareas, y revisa la salud.
import http from 'k6/http';
import { check, group, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8081';
const VUS = parseInt(__ENV.VUS || '10', 10);
const DURACION = __ENV.DURACION || '2m';

const erroresNegocio = new Rate('errores_negocio');
const latenciaListado = new Trend('latencia_listado_proyectos', true);

export const options = {
  scenarios: {
    carga_controlada: {
      executor: 'ramping-vus',
      startVUs: 1,
      stages: [
        { duration: '30s', target: VUS },   // subida gradual
        { duration: DURACION, target: VUS }, // carga sostenida
        { duration: '20s', target: 0 },     // bajada
      ],
      gracefulRampDown: '10s',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.02'],                 // menos del 2% de errores
    http_req_duration: ['p(95)<1500', 'p(99)<3000'], // p95 < 1.5 s en plan gratis
    errores_negocio: ['rate<0.02'],
    checks: ['rate>0.98'],
  },
  summaryTrendStats: ['avg', 'min', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

const JSON_HEADERS = { headers: { 'Content-Type': 'application/json' } };

// Despierta el servicio (el plan gratis lo duerme tras 15 min sin trafico)
export function setup() {
  for (let i = 0; i < 12; i++) {
    const r = http.get(`${BASE_URL}/actuator/health`, { timeout: '60s' });
    if (r.status === 200) return { listo: true };
    sleep(5);
  }
  throw new Error(`${BASE_URL} no respondio a tiempo`);
}

export default function () {
  let proyectos = [];

  group('Listar proyectos', () => {
    const r = http.post(`${BASE_URL}/buscarProyectos`, null, JSON_HEADERS);
    latenciaListado.add(r.timings.duration);
    const ok = check(r, {
      'listado 200': (res) => res.status === 200,
      'listado es arreglo': (res) => Array.isArray(res.json()),
    });
    erroresNegocio.add(!ok);
    if (ok) proyectos = r.json();
  });

  if (proyectos.length > 0) {
    const p = proyectos[Math.floor(Math.random() * proyectos.length)];
    group('Detalle y tareas', () => {
      const d = http.get(`${BASE_URL}/buscarProyecto?id_proyecto=${p.id_proyecto}`);
      const t = http.post(`${BASE_URL}/getTarea`, JSON.stringify({ id_proyecto: p.id_proyecto }), JSON_HEADERS);
      const ok = check(d, { 'detalle 200': (res) => res.status === 200 })
        && check(t, { 'tareas 200': (res) => res.status === 200 });
      erroresNegocio.add(!ok);
    });
  }

  group('Salud', () => {
    check(http.get(`${BASE_URL}/actuator/health`), { 'health 200': (res) => res.status === 200 });
  });

  sleep(1 + Math.random()); // tiempo de lectura del usuario
}
