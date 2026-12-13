export const fecha = (f) => {
  if (!f) return '—';
  const [a, m, d] = String(f).slice(0, 10).split('-');
  return `${d}/${m}/${a}`;
};
export const hoy = () => {
  const d = new Date();
  const z = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${z(d.getMonth() + 1)}-${z(d.getDate())}`;
};
// "Piso 8 - Hab. 801 - Cama 801A" -> "Piso 8 · Cama 801A"
export const ubicacionCorta = (u) => {
  if (!u) return '—';
  const partes = u.split(' - ');
  return partes.length === 3 ? `${partes[0]} · ${partes[2]}` : u;
};
export const pisoDe = (u) => (u || '').match(/Piso (\d+)/)?.[1] || '';
export const TIPOS_INGRESO = [
  ['cirugia', 'Cirugía'],
  ['complicacion', 'Complicación'],
  ['manejo_dolor', 'Manejo del dolor'],
  ['cuidado_paliativo', 'Cuidado paliativo']
];
export const DESTINOS = [
  ['casa', 'Casa'],
  ['ciudad_origen', 'Ciudad de origen'],
  ['rehabilitacion', 'Rehabilitación'],
  ['remision', 'Remisión a otra institución']
];
export const ESTADO_MASA = {
  sin_extraer: 'Sin extraer',
  extraida_parcial: 'Extraída parcialmente'
};
export const EPS = ['Sanitas', 'Nueva EPS', 'Sura', 'Compensar', 'Famisanar', 'Salud Total', 'Coosalud'];
