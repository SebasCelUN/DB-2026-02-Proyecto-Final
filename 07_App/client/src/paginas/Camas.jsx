import { useState } from 'react';
import { usarDatos } from '../usarDatos.js';
import { useSesion } from '../sesion.jsx';
import { api } from '../api.js';
import { Accion, Alerta, AvisoOk, Modal, Seleccion, SinAcceso } from '../componentes/Ui.jsx';
import Hospitalizar from './Hospitalizar.jsx';

export default function Camas() {
  const { sesion } = useSesion();
  const u = sesion.usuario;
  const { datos, error, recargar } = usarDatos('/camas');
  const [piso, setPiso] = useState('');
  const [cama, setCama] = useState(null);
  const [aviso, setAviso] = useState('');
  const [elegida, setElegida] = useState(null);
  const [fallo, setFallo] = useState('');
  const perm = u.permisos;

  async function cambiarEstado(c, estado) {
    setFallo('');
    try {
      await api(`/camas/${encodeURIComponent(c.codigo_zona)}`, { metodo: 'PATCH', cuerpo: { estado } });
      setElegida(null);
      setAviso(estado === 'mantenimiento' ? `Cama ${c.codigo_zona} en mantenimiento.` : `Cama ${c.codigo_zona} disponible.`);
      recargar();
    } catch (e) { setFallo(e.message); }
  }

  const filas = datos?.datos || [];
  const pisos = [...new Set(filas.map((c) => String(c.piso)))];
  const libres = filas.filter((c) => c.estado === 'disponible').length;

  return (
    <>
      <div className="titulo-fila">
        <div>
          <h1>Camas</h1>
          {datos?.datos && <span className="suave">{libres} libres de {filas.length}</span>}
        </div>
        {datos?.datos && (
          <div style={{ width: 220 }}>
            <Seleccion id="c-piso" etiqueta="Piso" valor={piso} onChange={setPiso} vacio="Todos los pisos"
              opciones={pisos.map((p) => [p, `Piso ${p}`])} />
          </div>
        )}
      </div>
      {(error || datos?.sinAcceso) && <SinAcceso que="las camas" />}
      {pisos.filter((p) => !piso || p === piso).map((p) => {
        const camas = filas.filter((c) => String(c.piso) === p);
        const n = camas.filter((c) => c.estado === 'disponible').length;
        return (
          <section className="piso" key={p}>
            <div className="piso-cabeza">
              <h2>Piso {p}</h2>
              <span className="suave"><strong style={{ color: 'var(--azul)' }}>{n}</strong> libres de {camas.length}</span>
            </div>
            <div className="camas">
              {camas.map((c) => {
                const usable = (c.estado === 'disponible' && (perm.hospitalizar || perm.camaMantenimiento))
                  || (c.estado === 'mantenimiento' && perm.camaMantenimiento);
                if (c.estado === 'disponible' && !usable) {
                  return <span key={c.codigo_zona} className="cama">{c.codigo_zona}</span>;
                }
                if (usable) {
                  return (
                    <button key={c.codigo_zona} type="button" className={'cama' + (c.estado === 'mantenimiento' ? ' cama-mant' : '')}
                      onClick={() => { setFallo(''); setElegida(c); }}
                      title={c.estado === 'mantenimiento' ? 'En mantenimiento' : 'Cama libre'}>{c.codigo_zona}</button>
                  );
                }
                const motivo = c.estado === 'mantenimiento' ? 'En mantenimiento' : `Ocupada por ${c.paciente || 'un paciente'}`;
                return (
                  <span key={c.codigo_zona} className="cama-gris" tabIndex={0} aria-label={`${c.codigo_zona}: ${motivo}`}>
                    <span className="cama">{c.codigo_zona}</span>
                    <span className="ayuda" role="tooltip">{motivo}</span>
                  </span>
                );
              })}
            </div>
          </section>
        );
      })}
      {elegida && (
        <Modal titulo={`Cama ${elegida.codigo_zona}`} onCerrar={() => setElegida(null)}>
          {fallo && <Alerta titulo="No se pudo cambiar">{fallo}</Alerta>}
          <div className="acciones-cama">
            {elegida.estado === 'disponible' ? (
              <>
                <Accion permitido={perm.hospitalizar} texto="Hospitalizar aquí" accion="hospitalizar" rol={u.rol}
                  onClick={() => { setCama(elegida.codigo_zona); setElegida(null); }} />
                <Accion permitido={perm.camaMantenimiento} secundario texto="Poner en mantenimiento" accion="cambiar el estado de las camas" rol={u.rol}
                  onClick={() => cambiarEstado(elegida, 'mantenimiento')} />
              </>
            ) : (
              <Accion permitido={perm.camaMantenimiento} texto="Marcar disponible" accion="cambiar el estado de las camas" rol={u.rol}
                onClick={() => cambiarEstado(elegida, 'disponible')} />
            )}
          </div>
        </Modal>
      )}
      {cama && (
        <Hospitalizar camaInicial={cama} onCerrar={() => setCama(null)}
          onListo={(id) => { setCama(null); setAviso(`Paciente hospitalizado (${id}).`); recargar(); }} />
      )}
      {aviso && <AvisoOk texto={aviso} onFin={() => setAviso('')} />}
    </>
  );
}
