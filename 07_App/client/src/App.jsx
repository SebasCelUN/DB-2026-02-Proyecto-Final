import { Navigate, NavLink, Route, Routes, useNavigate } from 'react-router-dom';
import { ProveedorSesion, useSesion, inicioDe } from './sesion.jsx';
import { api } from './api.js';
import { Marca } from './componentes/Logo.jsx';
import Ingreso from './paginas/Ingreso.jsx';
import Censo from './paginas/Censo.jsx';
import Camas from './paginas/Camas.jsx';
import Resumen from './paginas/Resumen.jsx';
import Alertas from './paginas/Alertas.jsx';
import Paciente from './paginas/Paciente.jsx';
import Agenda from './paginas/Agenda.jsx';
import Pacientes from './paginas/Pacientes.jsx';
import Consola from './componentes/Consola.jsx';

export default function App() {
  return (
    <ProveedorSesion>
      <Routes>
        <Route path="/ingresar" element={<Ingreso />} />
        <Route path="/*" element={<Protegida />} />
      </Routes>
    </ProveedorSesion>
  );
}


function Protegida() {
  const { sesion } = useSesion();
  if (!sesion) return <Navigate to="/ingresar" replace />;
  const u = sesion.usuario;
  return (
    <>
      <Encabezado />
      <main className="contenedor">
        <Routes>
          <Route path="/censo" element={<Censo />} />
          <Route path="/camas" element={<Camas />} />
          <Route path="/resumen" element={<Resumen />} />
          <Route path="/alertas" element={<Alertas />} />
          <Route path="/pacientes/:id" element={<Paciente />} />
          <Route path="/pacientes" element={<Pacientes />} />
          <Route path="/agenda" element={<Agenda />} />
          <Route path="*" element={<Navigate to={inicioDe(u)} replace />} />
        </Routes>
      </main>
      <Consola />
    </>
  );
}

function Encabezado() {
  const { sesion, cambiar } = useSesion();
  const ir = useNavigate();
  const u = sesion.usuario;
  const salir = async () => {
    try { await api('/logout', { metodo: 'POST' }); } catch { /* la sesión ya no existe */ }
    cambiar(null);
    ir('/ingresar');
  };
  const enlace = ({ isActive }) => (isActive ? 'activo' : undefined);
  return (
    <>
      <header className="encabezado">
        <div className="contenedor">
          <Marca />
          <div className="usuario">
            <div className="usuario-datos">
              <strong>{u.rol}</strong>
              <span>{u.correo}</span>
            </div>
            <button type="button" className="boton secundario chico" onClick={salir}>Salir</button>
          </div>
        </div>
      </header>
      <nav className="menu" aria-label="Menú principal">
        <div className="contenedor">
          <NavLink to="/censo" className={enlace}>Censo</NavLink>
          <NavLink to="/camas" className={enlace}>Camas</NavLink>
          <NavLink to="/resumen" className={enlace}>Panel de resumen</NavLink>
          <NavLink to="/alertas" className={enlace}>Alertas</NavLink>
          <NavLink to="/agenda" className={enlace}>Agenda de quimioterapia</NavLink>
          <NavLink to="/pacientes" end className={enlace}>Pacientes</NavLink>
        </div>
      </nav>
    </>
  );
}
