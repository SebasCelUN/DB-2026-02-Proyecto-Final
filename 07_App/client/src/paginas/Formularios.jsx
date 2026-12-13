import { useEffect, useState } from 'react';
import { api } from '../api.js';
import { Alerta, Campo, Modal, Seleccion } from '../componentes/Ui.jsx';
import { hoy } from '../formato.js';

// Ventana genérica: muestra el error de la base y deja el botón en gris
// hasta que se cambie algún dato (misma idea de la variante a).
function Ventana({ titulo, boton, listo, enviar, onCerrar, firma, children }) {
  const [error, setError] = useState(null);
  const [enviando, setEnviando] = useState(false);
  const bloqueado = error && error.firma === firma;
  const guardar = async () => {
    setEnviando(true);
    try { await enviar(); } catch (e) { setError({ mensaje: e.message, firma }); } finally { setEnviando(false); }
  };
  return (
    <Modal titulo={titulo} onCerrar={onCerrar} pie={<>
      <button type="button" className="boton secundario" onClick={onCerrar}>Cancelar</button>
      <button type="button" className="boton" disabled={!listo || bloqueado || enviando} onClick={guardar}>{enviando ? 'Guardando…' : boton}</button>
    </>}>
      {bloqueado && <Alerta titulo="No se pudo guardar">{error.mensaje}</Alerta>}
      {children}
    </Modal>
  );
}

export function AsignarMedico({ id, asignados, onCerrar, onListo }) {
  const [medicos, setMedicos] = useState(null);
  const [cedula, setCedula] = useState('');
  useEffect(() => { api('/opciones/medicos').then((r) => setMedicos(r.datos || [])).catch(() => setMedicos([])); }, []);
  const libres = (medicos || []).filter((m) => !asignados.includes(m.cedula));
  return (
    <Ventana titulo="Asignar médico" boton="Asignar" listo={!!cedula} firma={cedula} onCerrar={onCerrar}
      enviar={async () => { await api(`/hospitalizaciones/${id}/medicos`, { metodo: 'POST', cuerpo: { cedula } }); onListo('Médico asignado.'); }}>
      {medicos && <Seleccion id="am-med" etiqueta="Médico" valor={cedula} onChange={setCedula} vacio="Seleccione un médico"
        opciones={libres.map((m) => [m.cedula, `${m.nombre} · ${m.especialidad} · ${m.cargo}`])} />}
    </Ventana>
  );
}

export function AgregarPendiente({ id, onCerrar, onListo }) {
  const [texto, setTexto] = useState('');
  return (
    <Ventana titulo="Agregar pendiente" boton="Agregar" listo={!!texto.trim()} firma={texto} onCerrar={onCerrar}
      enviar={async () => { await api(`/hospitalizaciones/${id}/pendientes`, { metodo: 'POST', cuerpo: { descripcion: texto } }); onListo('Pendiente agregado.'); }}>
      <Campo id="ap-desc" etiqueta="Pendiente" valor={texto} onChange={setTexto} placeholder="Ej.: Valoración preanestésica" />
    </Ventana>
  );
}

const TIPOS_ESTUDIO = [['laboratorio', 'Laboratorio'], ['imagen', 'Imagen'], ['patologia', 'Patología'], ['cultivo', 'Cultivo']];

export function SolicitarEstudio({ id, cedulaPaciente, onCerrar, onListo }) {
  const [tipo, setTipo] = useState('laboratorio');
  const [desc, setDesc] = useState('');
  return (
    <Ventana titulo="Solicitar estudio" boton="Solicitar" listo={!!desc.trim()} firma={tipo + desc} onCerrar={onCerrar}
      enviar={async () => { await api(`/hospitalizaciones/${id}/estudios`, { metodo: 'POST', cuerpo: { tipo, descripcion: desc, cedulaPaciente } }); onListo('Estudio solicitado.'); }}>
      <div className="rejilla-2">
        <Seleccion id="se-tipo" etiqueta="Tipo" valor={tipo} onChange={setTipo} opciones={TIPOS_ESTUDIO} />
        <Campo id="se-desc" etiqueta="Descripción" valor={desc} onChange={setDesc} placeholder="Ej.: Hemograma completo" />
      </div>
    </Ventana>
  );
}

export function RegistrarResultado({ estudio, onCerrar, onListo }) {
  const [res, setRes] = useState('');
  return (
    <Ventana titulo="Registrar resultado" boton="Guardar" listo={!!res.trim()} firma={res} onCerrar={onCerrar}
      enviar={async () => { await api(`/estudios/${estudio.id_estudio}`, { metodo: 'PATCH', cuerpo: { resultado: res } }); onListo('Resultado registrado.'); }}>
      <div className="dos-lineas" style={{ padding: '14px 16px', background: 'var(--fondo)' }}>
        <strong>{estudio.descripcion}</strong><span>{estudio.tipo}</span>
      </div>
      <div className="campo">
        <label htmlFor="rr-res">Resultado</label>
        <textarea id="rr-res" rows={3} value={res} onChange={(e) => setRes(e.target.value)} />
      </div>
    </Ventana>
  );
}

const DESTINOS_SALIDA = [['casa', 'Casa'], ['trabajo', 'Trabajo'], ['urgencias', 'Urgencias']];

export function RegistrarSeguimiento({ ciclo, onCerrar, onListo }) {
  const [f, setF] = useState({ fechaSalida: ciclo.fecha || hoy(), destino: 'casa', sintomas: '' });
  const cambiar = (c) => (v) => setF((x) => ({ ...x, [c]: v }));
  const sintomas = f.sintomas.split(',').map((s) => s.trim().toLowerCase()).filter(Boolean);
  return (
    <Ventana titulo="Registrar salida del ciclo" boton="Guardar" listo={!!f.fechaSalida} firma={JSON.stringify(f)} onCerrar={onCerrar}
      enviar={async () => { await api(`/ciclos/${ciclo.id_ciclo}/seguimiento`, { metodo: 'POST', cuerpo: { ...f, sintomas } }); onListo('Seguimiento registrado.'); }}>
      <div className="rejilla-2">
        <Campo id="rs-fecha" etiqueta="Fecha de salida" tipo="date" valor={f.fechaSalida} onChange={cambiar('fechaSalida')} />
        <Seleccion id="rs-dest" etiqueta="Destino" valor={f.destino} onChange={cambiar('destino')} opciones={DESTINOS_SALIDA} />
      </div>
      <Campo id="rs-sint" etiqueta="Síntomas (separados por coma)" valor={f.sintomas} onChange={cambiar('sintomas')} placeholder="Ej.: náuseas, fatiga" />
    </Ventana>
  );
}

export function AgregarSintoma({ seguimiento, onCerrar, onListo }) {
  const [s, setS] = useState('');
  return (
    <Ventana titulo="Agregar síntoma" boton="Agregar" listo={!!s.trim()} firma={s} onCerrar={onCerrar}
      enviar={async () => { await api(`/seguimientos/${seguimiento}/sintomas`, { metodo: 'POST', cuerpo: { sintoma: s } }); onListo('Síntoma registrado.'); }}>
      <Campo id="as-sint" etiqueta="Síntoma" valor={s} onChange={setS} placeholder="Ej.: fiebre" />
    </Ventana>
  );
}
