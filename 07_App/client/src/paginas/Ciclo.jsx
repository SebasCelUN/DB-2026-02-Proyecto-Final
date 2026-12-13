import { useEffect, useState } from 'react';
import { api } from '../api.js';
import { Alerta, Campo, Modal, Seleccion } from '../componentes/Ui.jsx';
import { hoy } from '../formato.js';

const TIPOS = [['neoadyuvante', 'Neoadyuvante'], ['adyuvante', 'Adyuvante'], ['paliativo', 'Paliativo'], ['curativo', 'Curativo']];

// sp_programar_ciclo. Si la silla tiene un ciclo que se cruza (RN1) o está en
// mantenimiento (RN3), se muestra la alerta y el botón queda en gris hasta
// que se cambie la silla, la fecha o el horario.
export default function Ciclo({ info, diagnosticos, onCerrar, onListo }) {
  const [op, setOp] = useState(null);
  const [f, setF] = useState({
    cedulaMedico: '', codigoSilla: '', codigoCie10: diagnosticos[0]?.codigo_cie10 || '',
    fecha: hoy(), horaInicio: '08:00', horaFin: '11:00', tipoCiclo: 'adyuvante', protocolo: ''
  });
  const [error, setError] = useState(null);
  const [enviando, setEnviando] = useState(false);
  useEffect(() => { api('/opciones/ciclo').then(setOp).catch((e) => setError({ mensaje: e.message })); }, []);

  const cambiar = (c) => (v) => setF((x) => ({ ...x, [c]: v }));
  const firma = JSON.stringify(f);
  const bloqueado = error && error.firma === firma;
  const completo = f.cedulaMedico && f.codigoSilla && f.codigoCie10 && f.fecha && f.horaInicio && f.horaFin;
  const guardar = async () => {
    setEnviando(true);
    try {
      const r = await api('/ciclos', { metodo: 'POST', cuerpo: { ...f, cedulaPaciente: info.cedula_paciente } });
      onListo(r.id);
    } catch (e) {
      setError({ mensaje: e.message, firma });
    } finally {
      setEnviando(false);
    }
  };
  const lista = (r, fn) => (r?.datos || []).map(fn);

  return (
    <Modal titulo="Programar ciclo de quimioterapia" onCerrar={onCerrar} pie={<>
      <button type="button" className="boton secundario" onClick={onCerrar}>Cancelar</button>
      <button type="button" className="boton" disabled={!completo || bloqueado || enviando} onClick={guardar}>
        {enviando ? 'Guardando…' : 'Programar'}
      </button>
    </>}>
      {bloqueado && <Alerta titulo="No se pudo programar">{error.mensaje}</Alerta>}
      <div className="dos-lineas" style={{ padding: '14px 16px', background: 'var(--fondo)' }}>
        <strong>{info.paciente}</strong><span>CC {info.cedula_paciente}</span>
      </div>
      {!op ? <p className="suave">Cargando opciones…</p> : (
        <>
          <div className="rejilla-2">
            <Seleccion id="c-med" etiqueta="Médico especialista" valor={f.cedulaMedico} onChange={cambiar('cedulaMedico')}
              vacio="Seleccione un médico" opciones={lista(op.medicos, (m) => [m.cedula, `${m.nombre} · ${m.especialidad}`])} />
            <Seleccion id="c-silla" etiqueta="Silla" valor={f.codigoSilla} onChange={cambiar('codigoSilla')}
              vacio="Seleccione una silla" opciones={lista(op.sillas, (s) => [s.codigo_zona, `${s.codigo_zona}${s.estado === 'mantenimiento' ? ' (mantenimiento)' : ''}`])} />
            <Seleccion id="c-dx" etiqueta="Diagnóstico" valor={f.codigoCie10} onChange={cambiar('codigoCie10')}
              opciones={lista(op.diagnosticos, (d) => [d.codigo_cie10, `${d.codigo_cie10} · ${d.descripcion}`])} />
            <Campo id="c-fecha" etiqueta="Fecha" tipo="date" valor={f.fecha} onChange={cambiar('fecha')} />
            <Campo id="c-ini" etiqueta="Hora de inicio" tipo="time" valor={f.horaInicio} onChange={cambiar('horaInicio')} />
            <Campo id="c-fin" etiqueta="Hora de fin" tipo="time" valor={f.horaFin} onChange={cambiar('horaFin')} />
            <Seleccion id="c-tipo" etiqueta="Tipo de ciclo" valor={f.tipoCiclo} onChange={cambiar('tipoCiclo')} opciones={TIPOS} />
            <Campo id="c-prot" etiqueta="Protocolo" valor={f.protocolo} onChange={cambiar('protocolo')} placeholder="Ej.: Paclitaxel semanal" maxLength={50} />
          </div>
        </>
      )}
    </Modal>
  );
}
