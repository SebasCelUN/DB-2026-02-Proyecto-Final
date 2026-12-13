import { Link } from 'react-router-dom';
import { usarDatos } from '../usarDatos.js';
import { Conteo, SinAcceso } from '../componentes/Ui.jsx';
import { fecha, ubicacionCorta } from '../formato.js';

const Titulo = ({ texto, n }) => (
  <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
    <h2 style={{ fontSize: 20 }}>{texto}</h2>
    {n != null && <span className="conteo" style={{ background: '#C0392B', color: '#fff' }}>{n}</span>}
  </div>
);

const Paciente = ({ id, nombre }) => (id ? <Link to={`/pacientes/${id}`} style={{ fontWeight: 600 }}>{nombre}</Link> : <strong>{nombre}</strong>);

export default function Alertas() {
  const { datos, error } = usarDatos('/alertas');
  if (error) return <SinAcceso que="las alertas" />;
  if (!datos) return <p className="cargando">Cargando…</p>;
  const { noEgreso, masas } = datos;
  return (
    <>
      <h1>Alertas</h1>
      <section style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        <Titulo texto="No pueden egresar" n={noEgreso.datos?.length} />
        {noEgreso.sinAcceso ? <SinAcceso que="esta alerta" /> : (
          <div className="panel tabla-caja">
            <table className="tabla" style={{ minWidth: 760 }}>
              <thead><tr>
                <th scope="col" style={{ width: '34%' }}>Paciente</th>
                <th scope="col" style={{ width: '18%' }}>Ubicación</th>
                <th scope="col" className="centro" style={{ width: '16%' }}>Pendientes</th>
                <th scope="col" className="centro" style={{ width: '16%' }}>Estudios sin resultado</th>
                <th scope="col" className="centro" style={{ width: '16%' }}>Cirugías sin realizar</th>
              </tr></thead>
              <tbody>
                {noEgreso.datos.map((f) => (
                  <tr key={f.id_hospitalizacion}>
                    <td><Paciente id={f.id_hospitalizacion} nombre={f.paciente} /></td>
                    <td style={{ whiteSpace: 'nowrap' }}>{ubicacionCorta(f.ubicacion)}</td>
                    <td className="centro"><Conteo n={f.pendientes} /></td>
                    <td className="centro"><Conteo n={f.estudios} /></td>
                    <td className="centro"><Conteo n={f.cirugias} /></td>
                  </tr>
                ))}
                {!noEgreso.datos.length && <tr><td colSpan={5} className="vacio">Todos los pacientes pueden egresar.</td></tr>}
              </tbody>
            </table>
          </div>
        )}
      </section>
      <section style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        <Titulo texto="Masas malignas sin extraer" n={masas.datos?.length} />
        {masas.sinAcceso ? <SinAcceso que="esta alerta" /> : (
          <div className="panel tabla-caja">
            <table className="tabla" style={{ minWidth: 760 }}>
              <thead><tr>
                <th scope="col" style={{ width: '30%' }}>Paciente</th>
                <th scope="col" style={{ width: '36%' }}>Localización</th>
                <th scope="col" style={{ width: '16%' }}>Detectada</th>
                <th scope="col" style={{ width: '18%' }}>Cirugía</th>
              </tr></thead>
              <tbody>
                {masas.datos.map((m) => (
                  <tr key={m.id_masa + (m.id_cirugia || '')}>
                    <td><strong>{m.paciente}</strong></td>
                    <td>{m.localizacion}</td>
                    <td>{fecha(m.fecha_deteccion)}</td>
                    <td>{m.id_cirugia
                      ? <span className="etiqueta-estado azul">Programada {m.fecha_cirugia ? fecha(m.fecha_cirugia) : ''}</span>
                      : <span className="etiqueta-estado rojo">Sin programar</span>}</td>
                  </tr>
                ))}
                {!masas.datos.length && <tr><td colSpan={4} className="vacio">No hay masas malignas pendientes de extracción.</td></tr>}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </>
  );
}
