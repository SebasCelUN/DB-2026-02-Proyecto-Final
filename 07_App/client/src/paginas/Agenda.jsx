import { usarDatos } from '../usarDatos.js';
import { SinAcceso } from '../componentes/Ui.jsx';
import { fecha, ubicacionCorta } from '../formato.js';

// vista_agenda_quimio: ciclos de quimioterapia programados.
export default function Agenda() {
  const { datos, error } = usarDatos('/agenda');
  const filas = datos?.datos || [];
  return (
    <>
      <div className="titulo-fila">
        <div>
          <h1>Agenda de quimioterapia</h1>
          {datos?.datos && <span className="suave">{filas.length} ciclos programados</span>}
        </div>
      </div>
      {(error || datos?.sinAcceso) && <SinAcceso que="la agenda" />}
      {datos?.datos && (
        <div className="panel tabla-caja">
          <table className="tabla">
            <thead><tr>
              <th scope="col" style={{ width: '12%' }}>Fecha</th>
              <th scope="col" style={{ width: '11%' }}>Horario</th>
              <th scope="col" style={{ width: '24%' }}>Paciente</th>
              <th scope="col" style={{ width: '17%' }}>Silla</th>
              <th scope="col" style={{ width: '20%' }}>Protocolo</th>
              <th scope="col" style={{ width: '16%' }}>Médico</th>
            </tr></thead>
            <tbody>
              {filas.map((c) => (
                <tr key={c.id_ciclo}>
                  <td>{fecha(c.fecha)}</td>
                  <td style={{ whiteSpace: 'nowrap' }}>{c.hora_inicio}–{c.hora_fin}</td>
                  <td><div className="dos-lineas"><strong style={{ fontWeight: 600 }}>{c.paciente}</strong><span>CC {c.cedula_paciente}</span></div></td>
                  <td style={{ whiteSpace: 'nowrap' }}>{ubicacionCorta(c.silla)}</td>
                  <td><div className="dos-lineas"><strong style={{ fontWeight: 400 }}>{c.protocolo_quimioterapia || '—'}</strong><span>{c.tipo_ciclo} · {c.codigo_cie10}</span></div></td>
                  <td>{c.medico}</td>
                </tr>
              ))}
              {!filas.length && <tr><td colSpan={6} className="vacio">No hay ciclos programados.</td></tr>}
            </tbody>
          </table>
        </div>
      )}
    </>
  );
}
