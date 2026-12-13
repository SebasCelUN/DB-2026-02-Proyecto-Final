import { usarDatos } from '../usarDatos.js';
import { SinAcceso } from '../componentes/Ui.jsx';

const Kpi = ({ titulo, valor, extra }) => (
  <div className="kpi">
    <span>{titulo}</span>
    <strong>{valor ?? '—'}{extra && valor != null && <small>{extra}</small>}</strong>
  </div>
);

export default function Resumen() {
  const { datos, error } = usarDatos('/resumen');
  if (error) return <SinAcceso que="el resumen" />;
  if (!datos) return <p className="cargando">Cargando…</p>;
  const diag = datos.diagnosticos.datos?.slice(0, 8) || [];
  const maxDiag = Math.max(1, ...diag.map((d) => d.total));
  return (
    <>
      <h1>Panel de resumen</h1>
      <div className="kpis">
        <Kpi titulo="Hospitalizados" valor={datos.hospitalizados} />
        <Kpi titulo="Camas libres" valor={datos.camasLibres} extra={`de ${datos.camasTotal}`} />
        <Kpi titulo="Pendientes abiertos" valor={datos.pendientes} />
        <Kpi titulo="Egresos hoy" valor={datos.egresosHoy} />
      </div>
      <div className="dos-columnas">
        <section className="seccion">
          <h2>Ocupación por piso</h2>
          {datos.pisos.sinAcceso ? <SinAcceso que="la ocupación por piso" /> : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
              {datos.pisos.datos.map((p) => (
                <div key={p.piso} style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                    <strong style={{ fontWeight: 600 }}>Piso {p.piso}</strong>
                    <span className="suave">{p.ocupadas} de {p.total_camas} camas ocupadas</span>
                  </div>
                  <div className="barra"><div style={{ width: `${Math.round((100 * p.ocupadas) / p.total_camas)}%` }} /></div>
                </div>
              ))}
            </div>
          )}
        </section>
        <section className="seccion">
          <h2>Hospitalizaciones por diagnóstico</h2>
          {datos.diagnosticos.sinAcceso ? <SinAcceso que="los diagnósticos" /> : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              {diag.map((d) => (
                <div key={d.codigo_cie10} className="fila-barra">
                  <span title={d.descripcion} style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                    <span className="chico suave">{d.codigo_cie10}</span> {d.descripcion}
                  </span>
                  <div className="barra clara"><div style={{ width: `${Math.round((100 * d.total) / maxDiag)}%` }} /></div>
                  <strong style={{ textAlign: 'right' }}>{d.total}</strong>
                </div>
              ))}
            </div>
          )}
        </section>
      </div>
    </>
  );
}
