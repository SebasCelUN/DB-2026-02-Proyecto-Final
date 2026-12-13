import { useCallback, useEffect, useState } from 'react';
import { api } from './api.js';

// Carga datos de la API y permite recargarlos después de una acción.
export function usarDatos(ruta) {
  const [datos, setDatos] = useState(null);
  const [error, setError] = useState(null);
  const cargar = useCallback(() => {
    setError(null);
    api(ruta).then(setDatos).catch(setError);
  }, [ruta]);
  useEffect(cargar, [cargar]);
  return { datos, error, recargar: cargar };
}
