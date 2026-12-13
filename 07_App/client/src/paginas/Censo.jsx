import { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { usarDatos } from '../usarDatos.js';
import { useSesion } from '../sesion.jsx';
import { Accion, Conteo, Mas, Seleccion, SinAcceso, AvisoOk } from '../componentes/Ui.jsx';
import { pisoDe, ubicacionCorta } from '../formato.js';
import Hospitalizar from './Hospitalizar.jsx';
import Registrar from './Registrar.jsx';

export default function Censo() {
  const { sesion } = useSesion();
  const u = sesion.usuario;
  const { datos, error, recargar } = usarDatos('/censo');
  const [texto, setTexto] = useState('');
  const [piso, setPiso] = useState('');
  const [medico, setMedico] = useState('');
  const [modal, setModal] = useState(null);
  const [aviso, setAviso] = useState('');

  const filas = datos?.datos || [];
  const pisos = [...new Set(filas.map((f) => pisoDe(f.ubicacion)))].sort();
  const medicos = [...new Set(filas.flatMap((f) => (f.medicos || '').split(', ').filter(Boolean)))].sort();
  const visibles = useMemo(() => filas.filter((f) => {
    const t = texto.trim().toLowerCase();
    if (t && !(`${f.paciente} ${f.num_registro} ${f.cedula_paciente}`.toLowerCase().includes(t))) return false;
    if (piso && pisoDe(f.ubicacion) !== piso) return false;
    if (medico && !(f.medicos || '').includes(medico)) return false;
    return true;
  }), [filas, texto, piso, medico]);

  return (
    <>
      <div className="titulo-fila">
        <div>
          <h1>Censo de hospitalizados</h1>
          {datos?.datos && <span className="suave">{filas.length} pacientes</span>}
        </div>
        <div className="acciones">
          <Accion permitido={u.permisos.registrarPaciente} secundario texto="Registrar paciente"
            accion="registrar pacientes" rol={u.rol} onClick={() => setModal('registrar')} />
          <Accion permitido={u.permisos.hospitalizar} texto="Hospitalizar" icono={<Mas />}
            accion="hospitalizar pacientes" rol={u.rol} onClick={() => setModal('hospitalizar')} />
        </div>
      </div>

      {error && <SinAcceso que="el censo" />}
      {datos?.sinAcceso && <SinAcceso que="el censo" />}
      {datos?.datos && (
        <>
          <div className="panel filtros">
            <div className="campo ancho">
              <label htmlFor="buscar">Buscar</label>
              <input id="buscar" type="search" placeholder="Nombre, cédula o registro"
                value={texto} onChange={(e) => setTexto(e.target.value)} />
            </div>
            <Seleccion id="piso" etiqueta="Piso" valor={piso} onChange={setPiso} vacio="Todos los pisos"
              opciones={pisos.map((p) => [p, `Piso ${p}`])} />
            <Seleccion id="medico" etiqueta="Médico" valor={medico} onChange={setMedico} vacio="Todos los médicos"
              opciones={medicos.map((m) => [m, m])} />
          </div>
          <div className="panel tabla-caja">
            <table className="tabla">
              <thead>
                <tr>
                  <th scope="col" style={{ width: '24%' }}>Paciente</th>
                  <th scope="col" style={{ width: '6%' }}>Edad</th>
                  <th scope="col" style={{ width: '14%' }}>Ubicación</th>
                  <th scope="col" style={{ width: '22%' }}>Diagnóstico</th>
                  <th scope="col" style={{ width: '13%' }}>Médicos</th>
                  <th scope="col" className="derecha" style={{ width: '5%' }}>Días</th>
                  <th scope="col" className="centro" style={{ width: '8%' }}>Pendientes</th>
                  <th scope="col" className="centro" style={{ width: '8%' }}>Estudios</th>
                </tr>
              </thead>
              <tbody>
                {visibles.map((f) => {
                  const meds = (f.medicos || '').split(', ').filter(Boolean);
                  return (
                    <tr key={f.id_hospitalizacion}>
                      <td><div className="dos-lineas">
                        <Link to={`/pacientes/${f.id_hospitalizacion}`} style={{ fontWeight: 600 }}>{f.paciente}</Link>
                        <span>{f.num_registro} · CC {f.cedula_paciente}</span>
                      </div></td>
                      <td>{f.edad ?? '—'}</td>
                      <td style={{ whiteSpace: 'nowrap' }}>{ubicacionCorta(f.ubicacion)}</td>
                      <td><div className="dos-lineas">
                        <strong style={{ fontWeight: 400 }}>{f.diagnostico_principal || '—'}</strong>
                        <span>{f.diagnosticos}</span>
                      </div></td>
                      <td><div className="dos-lineas">
                        <strong style={{ fontWeight: 400 }}>{meds[0] || '—'}</strong>
                        {meds.length > 1 && <span>y {meds.length - 1} más</span>}
                      </div></td>
                      <td className="derecha">{f.dias_estancia}</td>
                      <td className="centro"><Conteo n={f.pendientes_abiertos} /></td>
                      <td className="centro"><Conteo n={f.estudios_pendientes} /></td>
                    </tr>
                  );
                })}
                {!visibles.length && <tr><td colSpan={8} className="vacio">No hay pacientes con esos filtros.</td></tr>}
              </tbody>
            </table>
          </div>
        </>
      )}

      {modal === 'hospitalizar' && (
        <Hospitalizar onCerrar={() => setModal(null)}
          onListo={(id) => { setModal(null); setAviso(`Paciente hospitalizado (${id}).`); recargar(); }} />
      )}
      {modal === 'registrar' && (
        <Registrar onCerrar={() => setModal(null)}
          onListo={(ced) => { setModal(null); setAviso(`Paciente registrado (${ced}).`); }} />
      )}
      {aviso && <AvisoOk texto={aviso} onFin={() => setAviso('')} />}
    </>
  );
}
