export function Simbolo({ tam = 36, claro = false }) {
  const a = claro ? '#FFFFFF' : '#0D4E8F';
  return (
    <svg width={tam} height={tam} viewBox="0 0 32 32" aria-hidden="true">
      <ellipse cx="16" cy="8.2" rx="4.6" ry="7" fill={a} />
      <ellipse cx="16" cy="23.8" rx="4.6" ry="7" fill={a} />
      <ellipse cx="8.2" cy="16" rx="7" ry="4.6" fill="#1B8BD0" />
      <ellipse cx="23.8" cy="16" rx="7" ry="4.6" fill="#1B8BD0" />
      <circle cx="16" cy="16" r="2.4" fill={claro ? '#0D4E8F' : '#FFFFFF'} />
    </svg>
  );
}

export function Marca({ tam = 36 }) {
  return (
    <span className="marca">
      <Simbolo tam={tam} />
      <span className="marca-texto">
        <strong>Clínica Oncológica</strong>
        <span>Nacional</span>
      </span>
    </span>
  );
}
