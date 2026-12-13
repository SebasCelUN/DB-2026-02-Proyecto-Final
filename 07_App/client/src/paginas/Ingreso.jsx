import { useEffect, useState } from 'react';
import { Navigate, useNavigate } from 'react-router-dom';
import { api } from '../api.js';
import { useSesion, inicioDe } from '../sesion.jsx';
import { Marca } from '../componentes/Logo.jsx';
import { Alerta } from '../componentes/Ui.jsx';

export default function Ingreso() {
  const { sesion, cambiar } = useSesion();
  const ir = useNavigate();
  const [cuentas, setCuentas] = useState([]);
  const [area, setArea] = useState('operativa');
  const [correo, setCorreo] = useState('');
  const [clave, setClave] = useState('');
  const [error, setError] = useState('');
  const [enviando, setEnviando] = useState(false);

  useEffect(() => { api('/cuentas').then(setCuentas).catch(() => {}); }, []);

  // La contraseña aparece ya escrita cuando el correo es una cuenta de demostración.
  useEffect(() => {
    const c = cuentas.find((x) => x.correo === correo.trim().toLowerCase());
    setClave(c ? c.clave : '');
  }, [correo, cuentas]);

  if (sesion) return <Navigate to={inicioDe(sesion.usuario)} replace />;

  const delArea = cuentas.filter((c) => c.area === area);
  const ingresar = async (e) => {
    e.preventDefault();
    setError('');
    setEnviando(true);
    try {
      const r = await api('/login', { metodo: 'POST', cuerpo: { correo, clave, area } });
      cambiar(r);
      ir(inicioDe(r.usuario));
    } catch (err) {
      setError(err.message);
    } finally {
      setEnviando(false);
    }
  };

  return (
    <div className="ingreso">
      <svg className="ingreso-fondo" viewBox="0 0 32 32" aria-hidden="true">
        <ellipse cx="16" cy="8.2" rx="4.6" ry="7" fill="#fff" /><ellipse cx="16" cy="23.8" rx="4.6" ry="7" fill="#fff" />
        <ellipse cx="8.2" cy="16" rx="7" ry="4.6" fill="#fff" /><ellipse cx="23.8" cy="16" rx="7" ry="4.6" fill="#fff" />
      </svg>
      <form className="ingreso-caja" onSubmit={ingresar}>
        <div style={{ display: 'flex', justifyContent: 'center' }}><Marca tam={44} /></div>
        <h1>Iniciar sesión</h1>
        <div className="selector-area" role="group" aria-label="Área">
          {[['operativa', 'Operativa'], ['administrativa', 'Administrativa']].map(([v, t]) => (
            <button key={v} type="button" aria-pressed={area === v}
              onClick={() => { setArea(v); setCorreo(''); setError(''); }}>{t}</button>
          ))}
        </div>
        {error && <Alerta titulo="No se pudo ingresar">{error}</Alerta>}
        <div className="campo">
          <label htmlFor="correo">Correo</label>
          <div className="campo-icono">
            <span><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#4A5D75" strokeWidth="2" aria-hidden="true"><rect x="3" y="5" width="18" height="14" /><path d="M3 6l9 7 9-7" /></svg></span>
            <input id="correo" type="email" list="cuentas" autoComplete="username" required
              placeholder={delArea[0]?.correo || 'correo@clinica.demo'}
              value={correo} onChange={(e) => setCorreo(e.target.value)} />
            <datalist id="cuentas">{delArea.map((c) => <option key={c.correo} value={c.correo}>{c.rol}</option>)}</datalist>
          </div>
        </div>
        <div className="campo">
          <label htmlFor="clave">Contraseña</label>
          <div className="campo-icono">
            <span><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#4A5D75" strokeWidth="2" aria-hidden="true"><rect x="5" y="11" width="14" height="10" /><path d="M8 11V7a4 4 0 018 0v4" /></svg></span>
            <input id="clave" type="password" autoComplete="current-password" required
              value={clave} onChange={(e) => setClave(e.target.value)} />
          </div>
        </div>
        <button type="submit" className="boton ancho" disabled={enviando}>{enviando ? 'Ingresando…' : 'Ingresar'}</button>
      </form>
    </div>
  );
}
