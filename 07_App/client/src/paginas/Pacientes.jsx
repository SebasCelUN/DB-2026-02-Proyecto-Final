import { useMemo, useState } from 'react';
import { api } from '../api.js';
import { usarDatos } from '../usarDatos.js';
import { useSesion } from '../sesion.jsx';
import { Accion, Alerta, AvisoOk, SinAcceso } from '../componentes/Ui.jsx';
import { EPS } from '../formato.js';
import Registrar from './Registrar.jsx';

// Datos administrativos: EPS y teléfonos (UPDATE paciente, DELETE persona_telefono).
export default function Pacientes() {
  const { sesion } = useSesion();
  const u = sesion.usuario;
  const { datos, error, recargar } = usarDatos('/pacientes');
  const [texto, setTexto] = useState('');
  const [editando, setEditando] = useState(null); // { cedula, eps }
  const [registrar, setRegistrar] = useState(false);
  const [aviso, setAviso] = useState('');
  const [fallo, setFallo] = useState('');

  const filas = datos?.datos || [];
  const visibles = useMemo(() => {
    const t = texto.trim().toLowerCase();
    return filas.filter((p) => !t || `${p.nombre} ${p.cedula}`.toLowerCase().includes(t));
  }, [filas, texto]);

  const hacer = async (ruta, opciones, ok) => {
    setFallo('');
    try {
      await api(ruta, opciones);
      setAviso(ok);
      setEditando(null);
      recargar();
    } catch (e) {
      setFallo(e.message);
    }
  };

  return (
    <>
      <div className="titulo-fila">
        <div>
          <h1>Pacientes</h1>
          {datos?.datos && <span className="suave">{filas.length} registrados</span>}
        </div>
        <Accion permitido={u.permisos.registrarPaciente} texto="Registrar paciente"
          accion="registrar pacientes" rol={u.rol} onClick={() => setRegistrar(true)} />
      </div>
      {fallo && <Alerta titulo="No se pudo completar">{fallo}</Alerta>}
      {(error || datos?.sinAcceso) && <SinAcceso que="los pacientes" />}
      {datos?.datos && (
        <>
          <div className="panel filtros">
            <div className="campo ancho">
              <label htmlFor="p-buscar">Buscar</label>
              <input id="p-buscar" type="search" placeholder="Nombre o cédula" value={texto} onChange={(e) => setTexto(e.target.value)} />
            </div>
          </div>
          <div className="panel tabla-caja">
            <table className="tabla">
              <thead><tr>
                <th scope="col" style={{ width: '30%' }}>Paciente</th>
                <th scope="col" style={{ width: '10%' }}>Sangre</th>
                <th scope="col" style={{ width: '30%' }}>EPS</th>
                <th scope="col" style={{ width: '30%' }}>Teléfonos</th>
              </tr></thead>
              <tbody>
                {visibles.map((p) => (
                  <tr key={p.cedula}>
                    <td><div className="dos-lineas"><strong style={{ fontWeight: 600 }}>{p.nombre}</strong><span>CC {p.cedula}</span></div></td>
                    <td>{p.tipo_sangre || '—'}</td>
                    <td>
                      {editando?.cedula === p.cedula ? (
                        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                          <div className="campo" style={{ flex: 1 }}>
                            <label htmlFor={`eps-${p.cedula}`} style={{ position: 'absolute', width: 1, height: 1, overflow: 'hidden' }}>EPS</label>
                            <select id={`eps-${p.cedula}`} value={editando.eps} onChange={(e) => setEditando({ ...editando, eps: e.target.value })} style={{ height: 36 }}>
                              <option value="">Sin EPS</option>
                              {EPS.map((e) => <option key={e} value={e}>{e}</option>)}
                            </select>
                          </div>
                          <button type="button" className="boton chico" onClick={() => hacer(`/pacientes/${p.cedula}`, { metodo: 'PATCH', cuerpo: { eps: editando.eps } }, 'EPS actualizada.')}>Guardar</button>
                          <button type="button" className="boton chico secundario" onClick={() => setEditando(null)}>Cancelar</button>
                        </div>
                      ) : (
                        <div style={{ display: 'flex', gap: 12, alignItems: 'center', justifyContent: 'space-between' }}>
                          <span>{p.eps || 'Sin EPS'}</span>
                          <Accion chico secundario permitido={u.permisos.editarEps} texto="Cambiar" accion="cambiar la EPS" rol={u.rol}
                            onClick={() => setEditando({ cedula: p.cedula, eps: p.eps || '' })} />
                        </div>
                      )}
                    </td>
                    <td>
                      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
                        {(p.telefonos ? p.telefonos.split(',') : []).map((t) => (
                          <span key={t} className="etiqueta-estado azul" style={{ gap: 6, paddingRight: u.permisos.quitarTelefono ? 4 : 10 }}>
                            {t}
                            {u.permisos.quitarTelefono && (
                              <button type="button" aria-label={`Eliminar teléfono ${t}`} className="cerrar" style={{ width: 24, height: 24 }}
                                onClick={() => hacer(`/pacientes/${p.cedula}/telefonos/${t}`, { metodo: 'DELETE' }, 'Teléfono eliminado.')}>
                                <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="#0D4E8F" strokeWidth="3" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18" /></svg>
                              </button>
                            )}
                          </span>
                        ))}
                        {!p.telefonos && <span className="suave">Sin teléfono</span>}
                      </div>
                    </td>
                  </tr>
                ))}
                {!visibles.length && <tr><td colSpan={4} className="vacio">No hay pacientes con ese nombre.</td></tr>}
              </tbody>
            </table>
          </div>
        </>
      )}
      {registrar && <Registrar onCerrar={() => setRegistrar(false)}
        onListo={(c) => { setRegistrar(false); setAviso(`Paciente registrado (${c}).`); recargar(); }} />}
      {aviso && <AvisoOk texto={aviso} onFin={() => setAviso('')} />}
    </>
  );
}
