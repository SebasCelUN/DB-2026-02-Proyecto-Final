// Lee los permisos reales del usuario conectado (SHOW GRANTS, incluyendo
// los roles activos) y los traduce a las acciones de la aplicación.
// Así lo que la app muestra en gris coincide con lo que MySQL permite.

function parsear(grants) {
  const lista = [];
  for (const linea of grants) {
    // GRANT SELECT, INSERT ON `hospital`.`pendiente` TO ...
    // GRANT EXECUTE ON PROCEDURE `hospital`.`sp_dar_egreso` TO ...
    const m = linea.match(/^GRANT (.+?) ON (?:(PROCEDURE|FUNCTION) )?(\S+) TO /i);
    if (!m) continue;
    const privs = m[1].split(',').map((p) => p.trim().toUpperCase().replace(/\s*\(.*\)$/, ''));
    const objeto = m[3].replace(/`/g, '');
    const [esquema, tabla] = objeto.split('.');
    lista.push({ privs, esquema, tabla, tipo: (m[2] || 'TABLE').toUpperCase() });
  }
  return lista;
}

function tiene(lista, priv, tabla, tipo = 'TABLE') {
  return lista.some((g) => {
    const esquemaOk = g.esquema === '*' || g.esquema === 'hospital';
    if (!esquemaOk) return false;
    const todo = g.privs.includes('ALL PRIVILEGES') || g.privs.includes('ALL');
    if (g.tabla === '*') return todo || g.privs.includes(priv);
    if (g.tipo !== tipo || g.tabla !== tabla) return false;
    return todo || g.privs.includes(priv);
  });
}

export async function leerPermisos(pool) {
  const conn = await pool.getConnection();
  try {
    const [roles] = await conn.query('SELECT CURRENT_ROLE() AS roles');
    const activos = (roles[0].roles || '').split(',').map((r) => r.trim()).filter((r) => r && r !== 'NONE');
    const sql = activos.length
      ? `SHOW GRANTS FOR CURRENT_USER() USING ${activos.join(', ')}`
      : 'SHOW GRANTS';
    const [filas] = await conn.query(sql);
    const grants = filas.map((f) => Object.values(f)[0]);
    const lista = parsear(grants);
    return {
      registrarPaciente: tiene(lista, 'EXECUTE', 'sp_registrar_paciente', 'PROCEDURE'),
      hospitalizar: tiene(lista, 'EXECUTE', 'sp_hospitalizar', 'PROCEDURE'),
      trasladar: tiene(lista, 'EXECUTE', 'sp_trasladar_paciente', 'PROCEDURE'),
      programarCiclo: tiene(lista, 'EXECUTE', 'sp_programar_ciclo', 'PROCEDURE'),
      darEgreso: tiene(lista, 'EXECUTE', 'sp_dar_egreso', 'PROCEDURE'),
      quitarMedico: tiene(lista, 'DELETE', 'medico_hospitalizacion'),
      quitarDiagnostico: tiene(lista, 'DELETE', 'hospitalizacion_diagnostico'),
      marcarPendiente: tiene(lista, 'UPDATE', 'pendiente'),
      eliminarPendiente: tiene(lista, 'DELETE', 'pendiente'),
      cambiarEstadoCiclo: tiene(lista, 'UPDATE', 'tratamiento'),
      editarEps: tiene(lista, 'UPDATE', 'paciente'),
      quitarTelefono: tiene(lista, 'DELETE', 'persona_telefono'),
      asignarMedico: tiene(lista, 'INSERT', 'medico_hospitalizacion'),
      agregarPendiente: tiene(lista, 'INSERT', 'pendiente'),
      solicitarEstudio: tiene(lista, 'INSERT', 'estudio'),
      registrarResultado: tiene(lista, 'UPDATE', 'estudio'),
      registrarSeguimiento: tiene(lista, 'INSERT', 'seguimiento_post_cita'),
      agregarSintoma: tiene(lista, 'INSERT', 'seguimiento_sintoma'),
      quitarSintoma: tiene(lista, 'DELETE', 'seguimiento_sintoma'),
      camaMantenimiento: tiene(lista, 'UPDATE', 'zona_reposo')
    };
  } finally {
    conn.release();
  }
}
