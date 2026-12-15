// Cliente de la API. El token de la sesión se guarda en sessionStorage.
import { anotar } from './bitacora.js';

const CLAVE = 'clinica.sesion';

export function sesionGuardada() {
  try { return JSON.parse(sessionStorage.getItem(CLAVE)); } catch { return null; }
}
export function guardarSesion(s) {
  if (s) sessionStorage.setItem(CLAVE, JSON.stringify(s));
  else sessionStorage.removeItem(CLAVE);
}

export class ErrorApi extends Error {
  constructor(mensaje, codigo, estado) {
    super(mensaje);
    this.codigo = codigo;
    this.estado = estado;
  }
}

export async function api(ruta, { metodo = 'GET', cuerpo } = {}) {
  const s = sesionGuardada();
  const r = await fetch('/api' + ruta, {
    method: metodo,
    headers: {
      'content-type': 'application/json',
      ...(s ? { authorization: 'Bearer ' + s.token } : {})
    },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined
  });
  anotar(r.headers.get('x-mysql'), metodo);
  let datos = null;
  try { datos = await r.json(); } catch { /* sin cuerpo */ }
  if (!r.ok) {
    if (datos?.codigo === 'sesion') {
      guardarSesion(null);
      window.location.href = '/ingresar';
    }
    throw new ErrorApi(datos?.error || 'No se pudo completar la acción.', datos?.codigo, r.status);
  }
  return datos;
}
