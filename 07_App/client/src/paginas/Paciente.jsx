import { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { api } from '../api.js';
import { usarDatos } from '../usarDatos.js';
import { useSesion } from '../sesion.jsx';
import { Accion, Alerta, AvisoOk, SinAcceso } from '../componentes/Ui.jsx';
import { fecha, ubicacionCorta } from '../formato.js';
import Egreso from './Egreso.jsx';

const Hecho = ({ texto = 'Cumplido' }) => (
  <span className="cumplido">
    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#2E6B3A" strokeWidth="2.5" aria-hidden="true"><path d="M5 12l5 5 9-10" /></svg>
    {texto}
  </span>
);
const Dos = ({ a, b }) => <div className="dos-lineas"><strong style={{ fontWeight: 600 }}>{a}</strong><span>{b}</span></div>;
const Tarjeta = ({ titulo, r, vacio, children }) => (
  <section className="tarjeta">
    <h2>{titulo}</h2>
    {r.sinAcceso ? <div style={{ padding: 16 }}><SinAcceso que="esta sección" /></div>
      : r.datos.length ? children : <div className="vacio">{vacio}</div>}
  </section>
);

export default function Paciente() {
  const { id } = useParams();
  const ir = useNavigate();
  const { sesion } = useSesion();
  const u = sesion.usuario;
  const { datos, error, recargar } = usarDatos(`/hospitalizaciones/${id}`);
  const [egreso, setEgreso] = useState(false);
  const [aviso, setAviso] = useState('');
  const [fallo, setFallo] = useState('');

  const accion = async (ruta, metodo, texto) => {
    setFallo('');
    try {
      await api(ruta, { metodo });
      setAviso(texto);
      recargar();
    } catch (e) {
      setFallo(e.message);
    }
  };

  const volver = <Link to="/censo" className="volver">
    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#0D4E8F" strokeWidth="2.5" aria-hidden="true"><path d="M15 18l-6-6 6-6" /></svg>Censo
  </Link>;
  if (error) return <>{volver}<Alerta titulo="No se pudo abrir">{error.message}</Alerta></>;
  if (!datos) return <p className="cargando">Cargando…</p>;
  if (datos.sinAcceso) return <>{volver}<SinAcceso que="la información de este paciente" /></>;
  const { info, medicos, pendientes, estudios, cirugias, tratamientos } = datos;

  return (
    <>
      {volver}
      {fallo && <Alerta titulo="No se pudo completar">{fallo}</Alerta>}
      <section className="ficha">
        <div className="titulo-fila" style={{ alignItems: 'flex-start' }}>
          <div>
            <h1 style={{ fontSize: 28 }}>{info.paciente}</h1>
            <span className="suave">{info.num_registro} · CC {info.cedula_paciente}{info.edad != null && ` · ${info.edad} años`}</span>
          </div>
          <Accion permitido={u.permisos.darEgreso} texto="Dar egreso" accion="dar egresos" rol={u.rol} onClick={() => setEgreso(true)} />
        </div>
        <div className="ficha-datos">
          <div className="dato"><span>Ubicación</span><strong>{ubicacionCorta(info.ubicacion)}</strong></div>
          <div className="dato"><span>Ingreso</span><strong>{fecha(info.fecha_ingreso)}</strong></div>
          <div className="dato"><span>Estancia</span><strong>{info.dias_estancia} días</strong></div>
          <div className="dato"><span>Diagnósticos</span><strong>{info.diagnosticos || '—'}</strong></div>
          <div className="dato"><span>EPS</span><strong>{info.eps || '—'}</strong></div>
        </div>
      </section>
      <div className="tarjetas">
        <Tarjeta titulo="Médicos asignados" r={medicos} vacio="Sin médicos asignados.">
          {medicos.datos?.map((m) => (
            <div className="renglon" key={m.cedula_medico}>
              <Dos a={m.nombre} b={`${m.especialidad} · ${m.cargo}`} />
              <Accion chico secundario permitido={u.permisos.quitarMedico} texto="Quitar" accion="quitar médicos" rol={u.rol}
                onClick={() => accion(`/hospitalizaciones/${id}/medicos/${m.cedula_medico}`, 'DELETE', 'Médico retirado de la hospitalización.')} />
            </div>
          ))}
        </Tarjeta>
        <Tarjeta titulo="Pendientes" r={pendientes} vacio="Sin pendientes.">
          {pendientes.datos?.map((p) => (
            <div className="renglon" key={p.id_pendiente}>
              <Dos a={p.descripcion} b={`Registrado ${fecha(p.fecha_registro)}`} />
              {p.cumplido ? <Hecho /> : (
                <Accion chico secundario permitido={u.permisos.marcarPendiente} texto="Marcar cumplido" accion="marcar pendientes" rol={u.rol}
                  onClick={() => accion(`/pendientes/${p.id_pendiente}`, 'PATCH', 'Pendiente marcado como cumplido.')} />
              )}
            </div>
          ))}
        </Tarjeta>
        <Tarjeta titulo="Estudios" r={estudios} vacio="Sin estudios.">
          {estudios.datos?.map((e) => (
            <div className="renglon" key={e.id_estudio}>
              <Dos a={e.descripcion} b={`${e.tipo} · solicitado ${fecha(e.fecha_solicitud)}`} />
              {e.estado === 'pendiente' ? <span className="etiqueta-estado">Sin resultado</span> : <Hecho texto="Con resultado" />}
            </div>
          ))}
        </Tarjeta>
        <Tarjeta titulo="Cirugías" r={cirugias} vacio="Sin cirugías.">
          {cirugias.datos?.map((c) => (
            <div className="renglon" key={c.id_cirugia}>
              <Dos a={c.descripcion} b={c.fecha ? fecha(c.fecha) : 'Sin fecha'} />
              {c.realizada ? <Hecho texto="Realizada" /> : <span className="etiqueta-estado">Por realizar</span>}
            </div>
          ))}
        </Tarjeta>
        <Tarjeta titulo="Ciclos de tratamiento" r={tratamientos} vacio="Sin ciclos programados.">
          {tratamientos.datos?.map((t) => (
            <div className="renglon" key={t.id_ciclo}>
              <Dos a={`${t.protocolo_quimioterapia || t.tipo_ciclo}`} b={`Silla ${t.codigo_silla} · ${fecha(t.fecha)} · ${t.hora_inicio || ''}–${t.hora_fin || ''}`} />
              <span className={'etiqueta-estado' + (t.estado === 'programado' ? ' azul' : '')}>{t.estado}</span>
            </div>
          ))}
        </Tarjeta>
      </div>
      {egreso && (
        <Egreso info={info} onCerrar={() => setEgreso(false)}
          onListo={() => { setEgreso(false); ir('/censo'); }} />
      )}
      {aviso && <AvisoOk texto={aviso} onFin={() => setAviso('')} />}
    </>
  );
}
