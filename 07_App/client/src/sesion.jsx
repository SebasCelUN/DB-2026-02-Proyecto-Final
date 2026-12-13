import { createContext, useContext, useState } from 'react';
import { sesionGuardada, guardarSesion } from './api.js';

const Ctx = createContext(null);

export function ProveedorSesion({ children }) {
  const [sesion, setSesion] = useState(sesionGuardada);
  const cambiar = (s) => { guardarSesion(s); setSesion(s); };
  return <Ctx.Provider value={{ sesion, cambiar }}>{children}</Ctx.Provider>;
}

export const useSesion = () => useContext(Ctx);

// Admisiones no tiene permiso sobre vista_censo, así que empieza en Pacientes.
export const inicioDe = (u) => (u?.usuarioMysql === 'admisiones_1' ? '/pacientes' : '/censo');
