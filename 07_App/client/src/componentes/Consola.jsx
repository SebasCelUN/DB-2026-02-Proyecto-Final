import { useEffect, useRef, useState } from 'react';
import { leerEntradas, limpiar, segundos, suscribir } from '../bitacora.js';

// Consola tipo MySQL Workbench: cada sentencia que la app ejecutó en la base,
// con las filas afectadas o devueltas, los errores y el tiempo.
const CLAVE = 'clinica.consola';

export default function Consola() {
  // Oculta por defecto; la elección se recuerda en este navegador.
  const [visible, setVisible] = useState(() => localStorage.getItem(CLAVE) === 'visible');
  const [entradas, setEntradas] = useState(leerEntradas);
  const [abierta, setAbierta] = useState(false);
  const [soloCambios, setSoloCambios] = useState(false);
  const fin = useRef(null);

  useEffect(() => suscribir(setEntradas), []);
  useEffect(() => { if (abierta) fin.current?.scrollIntoView({ block: 'end' }); }, [entradas, abierta]);

  // En la barra cerrada se muestra la última sentencia que cambió algo (o falló).
  const mostrar = (v) => { setVisible(v); localStorage.setItem(CLAVE, v ? 'visible' : 'oculta'); };

  if (!visible) {
    return (
      <button type="button" className="consola-mostrar" onClick={() => { mostrar(true); setAbierta(true); }} title="Mostrar la consola MySQL">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" aria-hidden="true"><path d="M4 17l6-5-6-5M12 19h8" /></svg>
        MySQL
        {entradas.length > 0 && <span>{entradas.length}</span>}
      </button>
    );
  }

  const ultima = [...entradas].reverse().find((e) => e.tipo !== 'consulta') || entradas[entradas.length - 1];
  const visibles = soloCambios ? entradas.filter((e) => e.tipo !== 'consulta') : entradas;
  return (
    <section className={'consola' + (abierta ? ' abierta' : '')} aria-label="Consola MySQL">
      <div className="consola-barra">
        <button type="button" className="consola-titulo" onClick={() => setAbierta(!abierta)} aria-expanded={abierta}>
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3" aria-hidden="true"
            style={{ transform: abierta ? 'rotate(180deg)' : 'none' }}><path d="M6 15l6-6 6 6" /></svg>
          Consola MySQL
          <span className="consola-cuenta">{entradas.length} sentencia(s)</span>
        </button>
        {!abierta && ultima && (
          <span className={'consola-ultima ' + ultima.tipo}>{ultima.sql.split(' ').slice(0, 3).join(' ')} … → {ultima.mensaje}</span>
        )}
        {abierta && (
          <div className="consola-botones">
            <label><input type="checkbox" checked={soloCambios} onChange={(e) => setSoloCambios(e.target.checked)} /> Solo cambios y errores</label>
            <button type="button" className="consola-limpiar" onClick={limpiar}>Limpiar</button>
          </div>
        )}
        <button type="button" className="consola-ocultar" onClick={() => mostrar(false)} aria-label="Ocultar la consola" title="Ocultar la consola">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18" /></svg>
        </button>
      </div>
      {abierta && (
        <div className="consola-cuerpo">
          {visibles.length === 0 ? <p className="consola-vacia">Aún no hay sentencias.</p> : (
            <table>
              <thead><tr><th>#</th><th>Hora</th><th>Sentencia</th><th>Resultado</th><th>Tiempo</th></tr></thead>
              <tbody>
                {visibles.map((e) => (
                  <tr key={e.n} className={e.tipo}>
                    <td>{e.n}</td>
                    <td>{e.hora}</td>
                    <td className="consola-sql" title={e.sql}>{e.sql}</td>
                    <td title={e.nota}>{e.mensaje}{e.nota ? ' *' : ''}</td>
                    <td>{segundos(e.ms)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
          {entradas.some((e) => e.nota) && (
            <p className="consola-nota">* En un procedimiento, MySQL informa solo las filas afectadas por su última sentencia.</p>
          )}
          <div ref={fin} />
        </div>
      )}
    </section>
  );
}
