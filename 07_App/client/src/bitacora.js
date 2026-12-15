// Bitácora de MySQL en el navegador: guarda lo que el servidor informa en el
// encabezado X-MySQL de cada respuesta (sentencia, filas y tiempo).
const MAX = 300;
const CLAVE = 'clinica.bitacora';
// Se guarda en sessionStorage para que la consola no se borre al recargar.
let entradas = [];
try { entradas = JSON.parse(sessionStorage.getItem(CLAVE)) || []; } catch { entradas = []; }
let ultimaAccion = [];
let contador = entradas.length ? entradas[entradas.length - 1].n : 0;
const oyentes = new Set();

function avisar() {
  try { sessionStorage.setItem(CLAVE, JSON.stringify(entradas)); } catch { /* sin espacio */ }
  oyentes.forEach((f) => f(entradas));
}

export function anotar(encabezado, metodo) {
  if (!encabezado) return;
  let lista;
  try { lista = JSON.parse(decodeURIComponent(encabezado)); } catch { return; }
  lista = lista.map((e) => ({ ...e, n: ++contador }));
  entradas = [...entradas, ...lista].slice(-MAX);
  if (metodo !== 'GET') ultimaAccion = lista;
  avisar();
}

export function limpiar() { entradas = []; avisar(); }
export function suscribir(f) { oyentes.add(f); return () => oyentes.delete(f); }
export function leerEntradas() { return entradas; }

export function segundos(ms) {
  return (ms / 1000).toFixed(3).replace('.', ',') + ' s';
}

// Resumen de la última acción para el aviso verde: lo que cambió en la base.
export function resumenUltimaAccion() {
  const cambios = ultimaAccion.filter((e) => e.tipo === 'cambio' || e.tipo === 'procedimiento');
  if (!cambios.length) return '';
  const tiempo = ultimaAccion.reduce((t, e) => t + e.ms, 0);
  const filas = cambios.filter((e) => e.tipo === 'cambio').reduce((n, e) => n + e.filas, 0);
  const partes = [];
  if (cambios.some((e) => e.tipo === 'procedimiento')) partes.push('Procedimiento ejecutado');
  if (cambios.some((e) => e.tipo === 'cambio')) partes.push(`${filas} fila(s) afectada(s)`);
  partes.push(segundos(tiempo));
  return partes.join(' · ');
}
