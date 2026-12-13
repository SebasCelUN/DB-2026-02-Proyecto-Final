import { useEffect, useState } from 'react';
import { api } from '../api.js';
import { Alerta, Modal, Seleccion } from '../componentes/Ui.jsx';
import { ubicacionCorta } from '../formato.js';

// sp_trasladar_paciente. Variante (a): si la base rechaza la cama (RN2, RN3),
// alerta y botón en gris hasta elegir otra.
export default function Trasladar({ info, onCerrar, onListo }) {
  const [camas, setCamas] = useState(null);
  const [cama, setCama] = useState('');
  const [error, setError] = useState(null);
  const [enviando, setEnviando] = useState(false);

  useEffect(() => {
    api('/camas').then((r) => setCamas(r.datos || [])).catch((e) => setError({ mensaje: e.message }));
  }, []);

  const bloqueado = error && error.cama === cama;
  const guardar = async () => {
    setEnviando(true);
    try {
      await api(`/hospitalizaciones/${info.id_hospitalizacion}/traslado`, { metodo: 'POST', cuerpo: { cama } });
      onListo(cama);
    } catch (e) {
      setError({ mensaje: e.message, cama });
    } finally {
      setEnviando(false);
    }
  };

  return (
    <Modal titulo="Trasladar paciente" onCerrar={onCerrar} pie={<>
      <button type="button" className="boton secundario" onClick={onCerrar}>Cancelar</button>
      <button type="button" className="boton" disabled={!cama || bloqueado || enviando} onClick={guardar}>
        {enviando ? 'Guardando…' : 'Trasladar'}
      </button>
    </>}>
      {bloqueado && <Alerta titulo="No se pudo trasladar">{error.mensaje} Elija otra cama.</Alerta>}
      <div className="dos-lineas" style={{ padding: '14px 16px', background: 'var(--fondo)' }}>
        <strong>{info.paciente}</strong>
        <span>Cama actual: {ubicacionCorta(info.ubicacion)}</span>
      </div>
      {camas && (
        <Seleccion id="t-cama" etiqueta="Cama nueva" valor={cama} onChange={setCama} vacio="Seleccione una cama"
          error={bloqueado ? (error.mensaje.startsWith('RN3') ? 'Cama en mantenimiento' : 'Cama no disponible') : null}
          opciones={camas.map((c) => [c.codigo_zona, `Piso ${c.piso} · ${c.codigo_zona}`])} />
      )}
    </Modal>
  );
}
