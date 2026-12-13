import { useEffect, useState } from 'react';
import { api } from '../api.js';
import { Alerta, Campo, Modal, Seleccion } from '../componentes/Ui.jsx';
import { hoy, TIPOS_INGRESO } from '../formato.js';

// Variante (a): si la base rechaza la hospitalización (RN2, RN3), se muestra
// la alerta y el botón queda en gris hasta que se cambie la cama.
export default function Hospitalizar({ camaInicial = '', onCerrar, onListo }) {
  const [op, setOp] = useState(null);
  const [f, setF] = useState({
    cedulaPaciente: '', codigoCie10: '', cedulaMedico: '', fechaIngreso: hoy(),
    tipoIngreso: 'cirugia', plan: '', codigoCama: camaInicial
  });
  const [error, setError] = useState(null); // { mensaje, cama, firma }
  const [enviando, setEnviando] = useState(false);

  useEffect(() => { api('/opciones/hospitalizar').then(setOp).catch((e) => setError({ mensaje: e.message })); }, []);

  const cambiar = (campo) => (v) => setF((x) => ({ ...x, [campo]: v }));
  const firma = JSON.stringify(f);
  const bloqueado = error && error.firma === firma;
  const completo = f.cedulaPaciente && f.codigoCie10 && f.cedulaMedico && f.codigoCama && f.tipoIngreso;

  const guardar = async () => {
    setEnviando(true);
    try {
      const r = await api('/hospitalizaciones', { metodo: 'POST', cuerpo: f });
      onListo(r.id);
    } catch (e) {
      setError({ mensaje: e.message, cama: /^RN[23]/.test(e.message) ? f.codigoCama : null, firma });
    } finally {
      setEnviando(false);
    }
  };

  const lista = (r, fn) => (r?.datos || []).map(fn);
  const errorCama = bloqueado && error.cama === f.codigoCama
    ? (error.mensaje.startsWith('RN3') ? 'Cama en mantenimiento' : 'Cama ocupada') : null;

  return (
    <Modal titulo="Hospitalizar paciente" onCerrar={onCerrar} pie={<>
      <button type="button" className="boton secundario" onClick={onCerrar}>Cancelar</button>
      <button type="button" className="boton" disabled={!completo || bloqueado || enviando} onClick={guardar}>
        {enviando ? 'Guardando…' : 'Hospitalizar'}
      </button>
    </>}>
      {bloqueado && (
        <Alerta titulo="No se pudo hospitalizar">
          {error.mensaje}{error.cama ? ' Elija otra cama.' : ''}
        </Alerta>
      )}
      {!op ? <p className="suave">Cargando opciones…</p> : (
        <>
          <div className="rejilla-2">
            <Seleccion id="h-pac" etiqueta="Paciente" valor={f.cedulaPaciente} onChange={cambiar('cedulaPaciente')}
              vacio="Seleccione un paciente" opciones={lista(op.pacientes, (p) => [p.cedula, `${p.nombre} · CC ${p.cedula}`])} />
            <Seleccion id="h-dx" etiqueta="Diagnóstico" valor={f.codigoCie10} onChange={cambiar('codigoCie10')}
              vacio="Seleccione un diagnóstico" opciones={lista(op.diagnosticos, (d) => [d.codigo_cie10, `${d.codigo_cie10} · ${d.descripcion}`])} />
            <Seleccion id="h-med" etiqueta="Médico tratante" valor={f.cedulaMedico} onChange={cambiar('cedulaMedico')}
              vacio="Seleccione un médico" opciones={lista(op.medicos, (m) => [m.cedula, `${m.nombre} · ${m.especialidad}`])} />
            <Campo id="h-fecha" etiqueta="Fecha de ingreso" tipo="date" valor={f.fechaIngreso} onChange={cambiar('fechaIngreso')} />
            <Seleccion id="h-tipo" etiqueta="Tipo de ingreso" valor={f.tipoIngreso} onChange={cambiar('tipoIngreso')} opciones={TIPOS_INGRESO} />
            <Seleccion id="h-cama" etiqueta="Cama" valor={f.codigoCama} onChange={cambiar('codigoCama')} error={errorCama}
              vacio="Seleccione una cama" opciones={lista(op.camas, (c) => [c.codigo_zona, `Piso ${c.piso} · ${c.codigo_zona}`])} />
          </div>
          <Campo id="h-plan" etiqueta="Plan" valor={f.plan} onChange={cambiar('plan')} placeholder="Ej.: Mastectomía parcial derecha" maxLength={50} />
        </>
      )}
    </Modal>
  );
}
