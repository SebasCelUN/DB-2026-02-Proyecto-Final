import { useState } from 'react';
import { api } from '../api.js';
import { Alerta, Campo, Modal, Seleccion } from '../componentes/Ui.jsx';

const EPS = ['Sanitas', 'Nueva EPS', 'Sura', 'Compensar', 'Famisanar', 'Salud Total', 'Coosalud'];
const SANGRE = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

export default function Registrar({ onCerrar, onListo }) {
  const [nn, setNn] = useState(false);
  const [f, setF] = useState({ cedula: '', nombres: '', apellidos: '', fechaNacimiento: '', sexo: 'F', eps: '', tipoSangre: '', telefono: '' });
  const [error, setError] = useState('');
  const [enviando, setEnviando] = useState(false);
  const cambiar = (c) => (v) => setF((x) => ({ ...x, [c]: v }));

  const guardar = async () => {
    setError('');
    setEnviando(true);
    try {
      const r = await api('/pacientes', { metodo: 'POST', cuerpo: { ...f, nn } });
      onListo(r.cedula);
    } catch (e) {
      setError(e.message);
    } finally {
      setEnviando(false);
    }
  };

  const completo = nn || (f.cedula && f.nombres && f.apellidos);
  return (
    <Modal titulo="Registrar paciente" onCerrar={onCerrar} pie={<>
      <button type="button" className="boton secundario" onClick={onCerrar}>Cancelar</button>
      <button type="button" className="boton" disabled={!completo || enviando} onClick={guardar}>
        {enviando ? 'Guardando…' : 'Registrar'}
      </button>
    </>}>
      {error && <Alerta titulo="No se pudo registrar">{error}</Alerta>}
      <label className="casilla">
        <input type="checkbox" checked={nn} onChange={(e) => setNn(e.target.checked)} />
        Paciente sin identificar (NN)
      </label>
      {nn ? (
        <div className="codigo-nn">La base asignará un código temporal (NN-0001, NN-0002…) al guardar.</div>
      ) : (
        <div className="rejilla-2">
          <Campo id="r-ced" etiqueta="Número de documento" valor={f.cedula} onChange={cambiar('cedula')} inputMode="numeric" maxLength={20} />
          <Campo id="r-fn" etiqueta="Fecha de nacimiento" tipo="date" valor={f.fechaNacimiento} onChange={cambiar('fechaNacimiento')} />
          <Campo id="r-nom" etiqueta="Nombres" valor={f.nombres} onChange={cambiar('nombres')} maxLength={60} />
          <Campo id="r-ape" etiqueta="Apellidos" valor={f.apellidos} onChange={cambiar('apellidos')} maxLength={60} />
        </div>
      )}
      <div className="rejilla-2">
        <Seleccion id="r-sexo" etiqueta="Sexo" valor={f.sexo} onChange={cambiar('sexo')}
          opciones={[['F', 'Femenino'], ['M', 'Masculino'], ['I', 'Indeterminado']]} />
        <Seleccion id="r-eps" etiqueta="EPS" valor={f.eps} onChange={cambiar('eps')} vacio="Sin EPS" opciones={EPS.map((e) => [e, e])} />
        <Seleccion id="r-sangre" etiqueta="Tipo de sangre" valor={f.tipoSangre} onChange={cambiar('tipoSangre')} vacio="Sin dato" opciones={SANGRE.map((s) => [s, s])} />
        <Campo id="r-tel" etiqueta="Teléfono" valor={f.telefono} onChange={cambiar('telefono')} inputMode="tel" maxLength={20} />
      </div>
    </Modal>
  );
}
