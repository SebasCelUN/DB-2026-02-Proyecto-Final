// Bitácora de MySQL: anota cada sentencia que ejecuta la app con lo que
// respondió la base (filas afectadas o devueltas, error y tiempo), como la
// salida de MySQL Workbench. Se envía al navegador en el encabezado X-MySQL
// de cada respuesta, y la app la muestra en el aviso y en la consola.
import { AsyncLocalStorage } from 'node:async_hooks';
import mysql from 'mysql2/promise';

const almacen = new AsyncLocalStorage();
const MAX_SQL = 300;
const MAX_ENTRADAS = 20;

function plural(n, palabra) {
  return `${n} fila(s) ${palabra}`;
}

const NOTA_CALL = 'En un procedimiento, MySQL informa solo las filas afectadas por su última sentencia.';

function resumir(sql, resultado) {
  if (/^\s*CALL\b/i.test(sql) && !Array.isArray(resultado)) {
    return { tipo: 'procedimiento', filas: resultado.affectedRows, mensaje: 'OK, ' + plural(resultado.affectedRows, 'afectada(s)'), nota: NOTA_CALL };
  }
  if (!Array.isArray(resultado)) {
    // INSERT, UPDATE, DELETE, SET...
    return { tipo: 'cambio', filas: resultado.affectedRows, mensaje: plural(resultado.affectedRows, 'afectada(s)') };
  }
  const ultimo = resultado[resultado.length - 1];
  if (ultimo && !Array.isArray(ultimo) && 'affectedRows' in ultimo) {
    // CALL: conjuntos de resultados y al final el estado del procedimiento.
    // MySQL solo informa las filas afectadas por su última sentencia.
    const devueltas = resultado.filter(Array.isArray).reduce((n, r) => n + r.length, 0);
    return {
      tipo: 'procedimiento',
      filas: ultimo.affectedRows,
      mensaje: 'OK, ' + plural(ultimo.affectedRows, 'afectada(s)') + (devueltas ? `, ${plural(devueltas, 'devuelta(s)')}` : ''),
      nota: NOTA_CALL
    };
  }
  return { tipo: 'consulta', filas: resultado.length, mensaje: plural(resultado.length, 'devuelta(s)') };
}

export function registrar(sql, params, resultado, error, ms) {
  const lista = almacen.getStore();
  if (!lista || lista.length >= MAX_ENTRADAS) return;
  let texto = mysql.format(sql, params || []).replace(/\s+/g, ' ').trim();
  if (texto.length > MAX_SQL) texto = texto.slice(0, MAX_SQL) + '…';
  const base = { hora: new Date().toTimeString().slice(0, 8), sql: texto, ms: Math.round(ms * 10) / 10 };
  lista.push(error
    ? { ...base, tipo: 'error', mensaje: `Error ${error.errno ?? ''}: ${error.sqlMessage || error.message}`.trim() }
    : { ...base, ...resumir(texto, resultado) });
}

// Middleware: abre una bitácora por petición y la agrega a la respuesta.
export function conBitacora(req, res, next) {
  const lista = [];
  const json = res.json.bind(res);
  res.json = (cuerpo) => {
    if (lista.length && !res.headersSent) {
      res.set('X-MySQL', encodeURIComponent(JSON.stringify(lista)));
    }
    return json(cuerpo);
  };
  almacen.run(lista, next);
}
