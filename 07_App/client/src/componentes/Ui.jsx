import { useEffect, useState } from 'react';
import { resumenUltimaAccion } from '../bitacora.js';

export const Flecha = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#0D4E8F" strokeWidth="2.5" aria-hidden="true">
    <path d="M6 9l6 6 6-6" />
  </svg>
);

export function Seleccion({ id, etiqueta, valor, onChange, opciones, error, vacio, ancho }) {
  return (
    <div className={'campo' + (error ? ' error' : '') + (ancho ? ' ancho' : '')}>
      <label htmlFor={id}>{etiqueta}</label>
      <div className="seleccion">
        <select id={id} value={valor} onChange={(e) => onChange(e.target.value)} aria-invalid={!!error}>
          {vacio !== undefined && <option value="">{vacio}</option>}
          {opciones.map(([v, t]) => <option key={v} value={v}>{t}</option>)}
        </select>
        <Flecha />
      </div>
      {error && <span className="msg-error">{error}</span>}
    </div>
  );
}

export function Campo({ id, etiqueta, valor, onChange, tipo = 'text', ...resto }) {
  return (
    <div className="campo">
      <label htmlFor={id}>{etiqueta}</label>
      <input id={id} type={tipo} value={valor} onChange={(e) => onChange(e.target.value)} {...resto} />
    </div>
  );
}

// Botón en gris con aviso al pasar el mouse, para acciones que el rol no tiene permitidas.
export function Bloqueado({ texto, accion, rol, chico }) {
  return (
    <span className="bloqueo" tabIndex={0} aria-disabled="true">
      <span className={'boton' + (chico ? ' chico' : '')}>{texto}</span>
      <span className="ayuda" role="tooltip">Tu rol ({rol}) no tiene permiso para {accion}.</span>
    </span>
  );
}

export function Accion({ permitido, texto, accion, rol, onClick, chico, secundario, icono }) {
  if (!permitido) return <Bloqueado texto={texto} accion={accion} rol={rol} chico={chico} />;
  return (
    <button type="button" className={'boton' + (secundario ? ' secundario' : '') + (chico ? ' chico' : '')} onClick={onClick}>
      {icono}{texto}
    </button>
  );
}

export const Mas = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" strokeWidth="2.5" aria-hidden="true"><path d="M12 5v14M5 12h14" /></svg>
);

export function Alerta({ titulo, children }) {
  return (
    <div className="alerta" role="alert">
      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#A3261A" strokeWidth="2.2" aria-hidden="true" style={{ flexShrink: 0, marginTop: 1 }}>
        <circle cx="12" cy="12" r="9" /><path d="M12 7v6M12 16.5v.5" />
      </svg>
      <div><strong>{titulo}</strong><span>{children}</span></div>
    </div>
  );
}

export function SinAcceso({ que = 'esta información' }) {
  return (
    <div className="sin-acceso">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#4A5D75" strokeWidth="2" aria-hidden="true"><rect x="5" y="11" width="14" height="10" /><path d="M8 11V7a4 4 0 018 0v4" /></svg>
      {`Tu rol no tiene acceso a ${que}.`.replace(' a el ', ' al ')}
    </div>
  );
}

export function Conteo({ n }) {
  return Number(n) > 0 ? <span className="conteo">{n}</span> : <span className="cero">0</span>;
}

export function Modal({ titulo, onCerrar, children, pie }) {
  useEffect(() => {
    const f = (e) => e.key === 'Escape' && onCerrar();
    window.addEventListener('keydown', f);
    return () => window.removeEventListener('keydown', f);
  }, [onCerrar]);
  return (
    <div className="fondo-modal" onMouseDown={(e) => e.target === e.currentTarget && onCerrar()}>
      <div className="modal" role="dialog" aria-modal="true" aria-labelledby="modal-titulo">
        <div className="modal-cabeza">
          <h2 id="modal-titulo">{titulo}</h2>
          <button type="button" className="cerrar" aria-label="Cerrar" onClick={onCerrar}>
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" strokeWidth="2.5" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </button>
        </div>
        <div className="modal-cuerpo">{children}</div>
        {pie && <div className="modal-pie">{pie}</div>}
      </div>
    </div>
  );
}

export function AvisoOk({ texto, onFin }) {
  // Lo que respondió MySQL en la última acción, por ejemplo "1 fila(s) afectada(s) · 0,012 s".
  const [mysql] = useState(resumenUltimaAccion);
  useEffect(() => {
    const t = setTimeout(onFin, 5000);
    return () => clearTimeout(t);
  }, [onFin]);
  return (
    <div className="aviso-ok" role="status">
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" strokeWidth="2.5" aria-hidden="true"><path d="M5 12l5 5 9-10" /></svg>
      <div>
        {texto}
        {mysql && <small className="aviso-mysql">MySQL: {mysql}</small>}
      </div>
    </div>
  );
}
