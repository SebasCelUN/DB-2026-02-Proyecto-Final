import { useState } from 'react';
import { api } from '../api.js';
import { Alerta, Campo, Modal, Seleccion } from '../componentes/Ui.jsx';
import { DESTINOS, hoy, ubicacionCorta } from '../formato.js';

// Llama a sp_dar_egreso. Si RN5 lo impide, se muestra la alerta y el botón
// queda en gris hasta que se resuelvan los pendientes.
export default function Egreso({ info, onCerrar, onListo }) {
  const [f, setF] = useState({ fechaEgreso: hoy(), destino: 'casa', condicion: '' });
  const [error, setError] = useState('');
  const [enviando, setEnviando] = useState(false);
  const cambiar = (c) => (v) => setF((x) => ({ ...x, [c]: v }));

  const guardar = async () => {
    setEnviando(true);
    try {
      const r = await api(`/hospitalizaciones/${info.id_hospitalizacion}/egreso`, { metodo: 'POST', cuerpo: f });
      onListo(r.id);
    } catch (e) {
      setError(e.message);
    } finally {
      setEnviando(false);
    }
  };

  return (
    <Modal titulo="Dar egreso" onCerrar={onCerrar} pie={<>
      <button type="button" className="boton secundario" onClick={onCerrar}>Cancelar</button>
      <button type="button" className="boton" disabled={!!error || enviando} onClick={guardar}>
        {enviando ? 'Guardando…' : 'Dar egreso'}
      </button>
    </>}>
      {error && <Alerta titulo="No se puede dar egreso">{error}</Alerta>}
      <div className="dos-lineas" style={{ padding: '14px 16px', background: 'var(--fondo)' }}>
        <strong>{info.paciente}</strong>
        <span>{info.num_registro} · {ubicacionCorta(info.ubicacion)} · {info.dias_estancia} días</span>
      </div>
      <div className="rejilla-2">
        <Campo id="e-fecha" etiqueta="Fecha de egreso" tipo="date" valor={f.fechaEgreso} onChange={cambiar('fechaEgreso')} />
        <Seleccion id="e-dest" etiqueta="Destino" valor={f.destino} onChange={cambiar('destino')} opciones={DESTINOS} />
      </div>
      <div className="campo">
        <label htmlFor="e-cond">Condición al egreso</label>
        <textarea id="e-cond" rows={3} value={f.condicion} onChange={(e) => cambiar('condicion')(e.target.value)} />
      </div>
    </Modal>
  );
}
