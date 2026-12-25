export const C = {
  bg: '#0a0a0c',
  panel: '#111114',
  panelAlt: '#15151a',
  inset: '#0d0d10',
  border: '#2a2a30',
  borderStrong: '#3d3d47',
  amber: '#d4a017',
  amberDim: '#8a6a10',
  text: '#d4d4d8',
  textStrong: '#f0f0f0',
  dim: '#9a9aa2',
  faint: '#6e6e76',
  green: '#4fdd4f',
  greenDim: '#2a7a2a',
  red: '#e05050',
  redDim: '#7a1a1a',
  blue: '#4a9eff',
  violet: '#b070d8',
  cyan: '#58b8c8',
  orange: '#d08040',
  yellow: '#d8c060',
  mono: '"Consolas", "Courier New", monospace',
};

export const toneColor = (tone) => {
  switch (tone) {
    case 'good':
      return C.green;
    case 'bad':
      return C.red;
    case 'warn':
      return C.amber;
    case 'info':
      return C.blue;
    case 'violet':
      return C.violet;
    case 'cyan':
      return C.cyan;
    case 'orange':
      return C.orange;
    case 'neutral':
      return C.dim;
    default:
      return C.dim;
  }
};

export const toneBg = (tone) => {
  switch (tone) {
    case 'good':
      return 'rgba(79,221,79,0.12)';
    case 'bad':
      return 'rgba(224,80,80,0.14)';
    case 'warn':
      return 'rgba(212,160,23,0.14)';
    case 'info':
      return 'rgba(74,158,255,0.14)';
    case 'violet':
      return 'rgba(176,112,216,0.16)';
    case 'cyan':
      return 'rgba(88,184,200,0.14)';
    case 'orange':
      return 'rgba(208,128,64,0.14)';
    default:
      return 'rgba(154,154,162,0.12)';
  }
};

export const toneBarColor = (tone) => {
  switch (tone) {
    case 'good':
      return 'good';
    case 'bad':
      return 'bad';
    case 'info':
      return 'blue';
    case 'violet':
      return 'violet';
    case 'warn':
    case 'orange':
      return 'average';
    default:
      return undefined;
  }
};

export const classificationColor = (classification) => {
  const text = String(classification || '').toLowerCase();
  if (text.indexOf('safe') === 0) {
    return C.green;
  }
  if (text.indexOf('euclid') === 0) {
    return C.amber;
  }
  if (text.indexOf('keter') === 0) {
    return C.red;
  }
  if (text.indexOf('thaumiel') === 0) {
    return C.violet;
  }
  return C.dim;
};

export const classificationTone = (classification) => {
  const text = String(classification || '').toLowerCase();
  if (text.indexOf('safe') === 0) {
    return 'good';
  }
  if (text.indexOf('euclid') === 0) {
    return 'warn';
  }
  if (text.indexOf('keter') === 0) {
    return 'bad';
  }
  if (text.indexOf('thaumiel') === 0) {
    return 'violet';
  }
  return 'neutral';
};

export const statusTone = (status) => {
  const text = String(status || '').toLowerCase();
  if (text === 'contained' || text === 'active' || text === 'discovered' || text === 'unlocked' || text === 'subject ready') {
    return 'good';
  }
  if (text === 'breached' || text === 'revoked' || text === 'cancelled' || text === 'expired') {
    return 'bad';
  }
  if (text === 'proposed' || text === 'awaiting escort' || text === 'available') {
    return 'warn';
  }
  if (text === 'completed') {
    return 'info';
  }
  return 'neutral';
};

export const riskTone = (risk) => {
  switch (String(risk || '').toLowerCase()) {
    case 'low':
      return 'good';
    case 'medium':
      return 'warn';
    case 'high':
      return 'orange';
    case 'extreme':
      return 'bad';
    default:
      return 'neutral';
  }
};

export const riskColor = (risk) => {
  switch (String(risk || '').toLowerCase()) {
    case 'low':
      return C.green;
    case 'medium':
      return C.amber;
    case 'high':
      return C.orange;
    case 'extreme':
      return C.red;
    default:
      return C.dim;
  }
};

export const categoryColor = (category) => {
  switch (category) {
    case 'Containment':
      return '#c06060';
    case 'Medical':
      return '#60b0c0';
    case 'Engineering':
      return '#c0a050';
    case 'Cognitive':
      return '#a070c0';
    case 'Analytical':
      return '#60a0c8';
    case 'Insight':
      return '#b8b870';
    default:
      return '#808080';
  }
};

export const tagTone = (tag) => {
  switch (tag) {
    case 'POINTS':
      return 'good';
    case 'TECH':
      return 'info';
    case 'BONUS':
      return 'good';
    case 'PROJECT':
      return 'warn';
    case 'TEAM':
      return 'neutral';
    case 'INSIGHT':
      return 'violet';
    case 'SAFETY':
      return 'bad';
    case 'EXPERIMENT':
      return 'info';
    case 'OBJECTIVE':
      return 'violet';
    case 'DECAY':
      return 'bad';
    default:
      return 'neutral';
  }
};

export const clamp = (value, min, max) => Math.max(min, Math.min(max, value));
