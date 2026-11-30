/* ==========================================================================
   Elderly — Core: design primitives, data, router, actions
   ========================================================================== */

/* ------------------------------------------------------------------ Icons */
const ICONS = {
  'heart-pulse': '<path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z"/><path d="M3.2 12h5.3l.6-1.2 1.8 4 2.1-7 1.4 4.2h6"/>',
  'heart': '<path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z"/>',
  'home': '<path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 22V12h6v10"/>',
  'map': '<path d="M14.1 5.55a2 2 0 0 0 1.8 0l3.65-1.83A1 1 0 0 1 21 4.62v12.76a1 1 0 0 1-.55.9l-4.55 2.27a2 2 0 0 1-1.8 0l-4.2-2.1a2 2 0 0 0-1.8 0l-3.65 1.83A1 1 0 0 1 3 19.38V6.62a1 1 0 0 1 .55-.9l4.55-2.27a2 2 0 0 1 1.8 0z"/><path d="M15 5.76v15M9 3.24v15"/>',
  'history': '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/><path d="M12 7v5l3 2"/>',
  'settings': '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3"/><path d="M1 14h6M9 8h6M17 16h6"/>',
  'bell': '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/>',
  'bell-ring': '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/><path d="M2 8a8 8 0 0 1 2-5M22 8a8 8 0 0 0-2-5"/>',
  'plus': '<path d="M12 5v14M5 12h14"/>',
  'minus': '<path d="M5 12h14"/>',
  'chevron-right': '<path d="m9 18 6-6-6-6"/>',
  'chevron-left': '<path d="m15 18-6-6 6-6"/>',
  'chevron-down': '<path d="m6 9 6 6 6-6"/>',
  'arrow-left': '<path d="M19 12H5M12 19l-7-7 7-7"/>',
  'arrow-right': '<path d="M5 12h14M12 5l7 7-7 7"/>',
  'arrow-up-right': '<path d="M7 17 17 7M7 7h10v10"/>',
  'users': '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/>',
  'user': '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  'user-plus': '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M19 8v6M22 11h-6"/>',
  'user-check': '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="m16 11 2 2 4-4"/>',
  'calendar': '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
  'shield': '<path d="M20 13c0 5-3.5 7.5-8 9-4.5-1.5-8-4-8-9V6l8-3 8 3z"/>',
  'shield-check': '<path d="M20 13c0 5-3.5 7.5-8 9-4.5-1.5-8-4-8-9V6l8-3 8 3z"/><path d="m9 12 2 2 4-4"/>',
  'battery': '<rect x="2" y="7" width="18" height="10" rx="2"/><path d="M22 11v2"/>',
  'battery-full': '<rect x="2" y="7" width="18" height="10" rx="2"/><path d="M22 11v2"/><rect x="4" y="9" width="11" height="6" rx="1" fill="currentColor" stroke="none"/>',
  'battery-low': '<rect x="2" y="7" width="18" height="10" rx="2"/><path d="M22 11v2"/><rect x="4" y="9" width="4" height="6" rx="1" fill="currentColor" stroke="none"/>',
  'battery-charging': '<rect x="2" y="7" width="18" height="10" rx="2"/><path d="M22 11v2"/><path d="m11 5-3 7h4l-1 7 4-8h-4z" fill="currentColor" stroke="none"/>',
  'wifi': '<path d="M5 12.55a11 11 0 0 1 14 0M8.5 16.1a6.5 6.5 0 0 1 7 0M2 8.82a15 15 0 0 1 20 0"/><circle cx="12" cy="20" r="1" fill="currentColor"/>',
  'wifi-off': '<path d="m2 2 20 20"/><path d="M8.5 16.1a6.5 6.5 0 0 1 7 0M5 12.55a11 11 0 0 1 5-2.8M2 8.82a15 15 0 0 1 6-3.5M15 5.3a15 15 0 0 1 7 3.52"/><circle cx="12" cy="20" r="1" fill="currentColor"/>',
  'bluetooth': '<path d="m7 7 10 10-5 5V2l5 5L7 17"/>',
  'camera': '<path d="M14.5 4h-5L7 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2h-3z"/><circle cx="12" cy="13" r="3"/>',
  'alert-triangle': '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/><path d="M12 9v4"/><path d="M12 17h.01"/>',
  'alert-circle': '<circle cx="12" cy="12" r="10"/><path d="M12 8v4M12 16h.01"/>',
  'info': '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
  'phone': '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92z"/>',
  'phone-call': '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92z"/><path d="M15 3a4 4 0 0 1 4 4M15 7a1 1 0 0 1 1 1"/>',
  'message': '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/>',
  'check': '<path d="M20 6 9 17l-5-5"/>',
  'check-circle': '<circle cx="12" cy="12" r="10"/><path d="m8 12 3 3 5-6"/>',
  'x': '<path d="M18 6 6 18M6 6l12 12"/>',
  'x-circle': '<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6M9 9l6 6"/>',
  'clock': '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
  'download': '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><path d="m7 10 5 5 5-5M12 15V3"/>',
  'upload-cloud': '<path d="M4 14.9A7 7 0 1 1 15.7 8h1.8a4.5 4.5 0 0 1 2.5 8.2"/><path d="M12 12v9M8 17l4-4 4 4"/>',
  'copy': '<rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/>',
  'search': '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
  'edit': '<path d="M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z"/><path d="m15 5 4 4"/>',
  'lock': '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
  'activity': '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
  'thermometer': '<path d="M14 4v10.54a4 4 0 1 1-4 0V4a2 2 0 0 1 4 0Z"/>',
  'droplet': '<path d="M12 22a7 7 0 0 0 7-7c0-2-1-3.9-3-5.5s-3.5-4-4-6.5c-.5 2.5-2 4.9-4 6.5s-3 3.5-3 5.5a7 7 0 0 0 7 7Z"/>',
  'map-pin': '<path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="3"/>',
  'navigation': '<path d="m3 11 19-9-9 19-2-8z"/>',
  'refresh': '<path d="M21 12a9 9 0 1 1-3-6.7L21 8"/><path d="M21 3v5h-5"/>',
  'log-out': '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="m16 17 5-5-5-5M21 12H9"/>',
  'trash': '<path d="M3 6h18M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>',
  'eye': '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/>',
  'eye-off': '<path d="m2 2 20 20"/><path d="M10.6 5.2A9.9 9.9 0 0 1 12 5c6.5 0 10 7 10 7a18 18 0 0 1-2.3 3.3M6.6 6.6A18 18 0 0 0 2 12s3.5 7 10 7a9.6 9.6 0 0 0 4.2-.9"/><path d="M9.9 9.9a3 3 0 0 0 4.2 4.2"/>',
  'image': '<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.1-3.1a2 2 0 0 0-2.8 0L6 21"/>',
  'layers': '<path d="m12 2 9 5-9 5-9-5z"/><path d="m3 12 9 5 9-5M3 17l9 5 9-5"/>',
  'signal': '<path d="M2 20h.01M7 20v-4M12 20v-8M17 20V8M22 4v16"/>',
  'more': '<circle cx="5" cy="12" r="1" fill="currentColor"/><circle cx="12" cy="12" r="1" fill="currentColor"/><circle cx="19" cy="12" r="1" fill="currentColor"/>',
  'radio': '<circle cx="12" cy="12" r="2" fill="currentColor"/><path d="M4.9 19.1a10 10 0 0 1 0-14.2M19.1 4.9a10 10 0 0 1 0 14.2M7.8 16.2a6 6 0 0 1 0-8.4M16.2 7.8a6 6 0 0 1 0 8.4"/>',
  'band': '<path d="M9 3h6M9 21h6"/><rect x="6" y="6" width="12" height="12" rx="3"/><path d="M12 10v4M10 12h4"/>',
  'walk': '<circle cx="13" cy="4" r="2"/><path d="m10 22 2-7-2-3 1-5 4 3 3 1"/><path d="m6 12 3-2M14 14l3 3 3 5"/>',
  'footprints': '<path d="M4 16v-2.4C4 11.5 5.8 10 8 10s4 1.5 4 3.6V16a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2Z"/><path d="M8 6V4M6 4h4M16 22v-2.4c0-2.1 1.8-3.6 4-3.6s4 1.5 4 3.6V22a2 2 0 0 1-2 2h-4a2 2 0 0 1-2-2Z"/><path d="M20 12V10M18 10h4"/>',
  'zap': '<path d="M13 2 3 14h9l-1 8 10-12h-9z"/>',
  'file-text': '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M16 13H8M16 17H8M10 9H8"/>',
  'key': '<circle cx="7.5" cy="15.5" r="5.5"/><path d="m21 2-9.6 9.6M15.5 7.5l3 3"/>',
  'mail': '<rect x="2" y="4" width="20" height="16" rx="2"/><path d="m22 7-10 6L2 7"/>',
  'send': '<path d="m22 2-7 20-4-9-9-4z"/><path d="M22 2 11 13"/>',
  'share': '<circle cx="18" cy="5" r="3"/><circle cx="6" cy="12" r="3"/><circle cx="18" cy="19" r="3"/><path d="m8.6 13.5 6.8 4M15.4 6.5l-6.8 4"/>',
  'external-link': '<path d="M15 3h6v6M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
  'scan': '<path d="M3 7V5a2 2 0 0 1 2-2h2M17 3h2a2 2 0 0 1 2 2v2M21 17v2a2 2 0 0 1-2 2h-2M7 21H5a2 2 0 0 1-2-2v-2M7 12h10"/>',
  'qr': '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><path d="M14 14h3v3h-3zM20 14h1M14 20h1M18 18h3v3h-3z"/>',
  'power': '<path d="M18.4 6.6a9 9 0 1 1-12.8 0"/><path d="M12 2v10"/>',
  'volume': '<path d="M11 5 6 9H2v6h4l5 4z"/><path d="M15.5 8.5a5 5 0 0 1 0 7M18.5 5.5a9 9 0 0 1 0 13"/>',
  'vibrate': '<rect x="8" y="4" width="8" height="16" rx="2"/><path d="M4 9v6M2 11v2M20 9v6M22 11v2"/>',
  'moon': '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
  'sun': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  'sliders': '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3"/><path d="M1 14h6M9 8h6M17 16h6"/>',
  'filter': '<path d="M22 3H2l8 9.5V19l4 2v-8.5z"/>',
  'list': '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
  'grid': '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
  'route': '<circle cx="6" cy="19" r="3"/><circle cx="18" cy="5" r="3"/><path d="M9 19h5a4 4 0 0 0 0-8H8a4 4 0 0 1 0-8h2"/>',
  'siren': '<path d="M7 18v-6a5 5 0 0 1 10 0v6"/><path d="M5 21h14M21 12h1M4 12H2M4.6 5.6 3.5 4.5M19.4 5.6l1.1-1.1"/><path d="M12 2v1"/>',
  'timer': '<path d="M10 2h4M12 14l3-3"/><circle cx="12" cy="14" r="8"/>',
  'life-buoy': '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="4"/><path d="m4.9 4.9 4.2 4.2M14.9 14.9l4.2 4.2M19.1 4.9l-4.2 4.2M9.1 14.9l-4.2 4.2"/>',
  'help-circle': '<circle cx="12" cy="12" r="10"/><path d="M9.1 9a3 3 0 0 1 5.8 1c0 2-3 3-3 3M12 17h.01"/>',
  'smartphone': '<rect x="5" y="2" width="14" height="20" rx="2"/><path d="M12 18h.01"/>',
  'wifi-router': '<rect x="2" y="14" width="20" height="8" rx="2"/><path d="M6.5 18h.01M9.5 18h.01M15 18h3M12 10V6M8 6a5.7 5.7 0 0 1 8 0M5 3a10 10 0 0 1 14 0"/>',
  'link': '<path d="M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7l-1.7 1.7"/><path d="M14 11a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7l1.7-1.7"/>',
  'unlink': '<path d="m18.8 5.2-1.4 1.4M21.5 12H23M12 2v1.5M5.2 5.2l1.4 1.4M2 12h1.5M8.5 8.5l-3-3M15.5 15.5l3 3M10 14a5 5 0 0 0 7 .5M14 10a5 5 0 0 0-7-.5"/>',
  'id-card': '<rect x="2" y="5" width="20" height="14" rx="2"/><circle cx="8" cy="11" r="2"/><path d="M5 16c.5-1.5 1.5-2 3-2s2.5.5 3 2M14 10h4M14 14h4"/>',
  'star': '<path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8-6.2-3.2L5.8 21 7 14.2 2 9.3l6.9-1z"/>',
  'sparkles': '<path d="m12 3 1.9 5.6L19.5 10.5l-5.6 1.9L12 18l-1.9-5.6L4.5 10.5l5.6-1.9z"/><path d="M19 15v4M17 17h4M5 3v3M3.5 4.5h3"/>',
  'sunrise': '<path d="M12 2v6M4.2 10.2l1.4 1.4M2 18h2M20 18h2M18.4 11.6l1.4-1.4M22 22H2M16 18a4 4 0 0 0-8 0"/><path d="m8 6 4-4 4 4"/>',
  'database': '<ellipse cx="12" cy="5" rx="9" ry="3"/><path d="M3 5v14c0 1.7 4 3 9 3s9-1.3 9-3V5"/><path d="M3 12c0 1.7 4 3 9 3s9-1.3 9-3"/>',
  'server': '<rect x="2" y="2" width="20" height="8" rx="2"/><rect x="2" y="14" width="20" height="8" rx="2"/><path d="M6 6h.01M6 18h.01"/>',
  'cloud-off': '<path d="m2 2 20 20"/><path d="M5.8 5.8A7 7 0 0 0 4 14.9M10 3.3A7 7 0 0 1 15.7 8h1.8a4.5 4.5 0 0 1 3.8 6.9M9 20h8a4.5 4.5 0 0 0 3-1.5"/>',
  'crosshair': '<circle cx="12" cy="12" r="10"/><path d="M22 12h-4M6 12H2M12 6V2M12 22v-4"/>',
  'pause': '<rect x="6" y="4" width="4" height="16" rx="1"/><rect x="14" y="4" width="4" height="16" rx="1"/>',
  'play': '<path d="m6 3 14 9-14 9z"/>',
  'circle': '<circle cx="12" cy="12" r="10"/>',
  'circle-dot': '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="3" fill="currentColor"/>',
  'badge-check': '<path d="M3.85 8.62a4 4 0 0 1 4.78-4.77 4 4 0 0 1 6.74 0 4 4 0 0 1 4.78 4.78 4 4 0 0 1 0 6.74 4 4 0 0 1-4.77 4.78 4 4 0 0 1-6.75 0 4 4 0 0 1-4.78-4.77 4 4 0 0 1 0-6.76Z"/><path d="m9 12 2 2 4-4"/>',
};

function ic(name, size, cls) {
  const body = ICONS[name] || ICONS['circle'];
  const s = size ? ` width="${size}" height="${size}"` : '';
  return `<svg${s} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" class="${cls || ''}" aria-hidden="true">${body}</svg>`;
}

/* ------------------------------------------------------------------ Data */
const DB = {
  dateLong: 'Minggu, 29 November 2026',
  dateShort: '29 Nov 2026',
  rt: { name: 'Pak Hendra', role: 'Ketua RT 04', area: 'RT 04 / RW 02', village: 'Kelurahan Srodol Wetan', code: 'SRD-RT04-2X9', elders: 12 },
  family: { name: 'Rina', relation: 'Anak kandung', wa: '0812-9876-5432' },
  volunteer: { name: 'Bu Sari Rahmawati', short: 'Sari', block: 'Blok B', wa: '0812-3456-7801', backup: 'Mas Andi Pratama' },
  volunteers: [
    { name: 'Bu Sari Rahmawati', initials: 'SR', tone: 'emerald', phone: '0812-3456-7801', block: 'Blok B', role: 'Relawan utama', status: 'Aktif', chip: 'ok' },
    { name: 'Mas Andi Pratama', initials: 'AP', tone: 'slate', phone: '0812-3456-7802', block: 'Blok B & C', role: 'Relawan cadangan', status: 'Aktif', chip: 'ok' },
    { name: 'Pak Bambang Sutrisno', initials: 'BS', tone: 'amber', phone: '0812-3456-7803', block: 'Blok C', role: 'Relawan utama', status: 'Menunggu verifikasi', chip: 'warn' },
  ],
  elders: [
    { key: 'budi', name: 'Pak Budi Santoso', call: 'Pak Budi', age: 68, house: 'B14', block: 'Blok B', device: 'BAND-001', cluster: 'Klaster B-1', volunteer: 'Bu Sari', status: 'danger', statusText: 'Kemungkinan jatuh', time: '08.31', note: 'Ditangani Bu Sari · keluarga sudah diberi tahu', family: 'Rina (anak kandung)', band: 82, charging: false, bpm: 78, spo2: 97, temp: 34.2 },
    { key: 'darmo', name: 'Mbah Darmo', call: 'Mbah Darmo', age: 74, house: 'B09', block: 'Blok B', device: 'BAND-003', cluster: 'Klaster B-1', volunteer: 'Bu Sari', status: 'warn', statusText: 'Belum check-in', time: 'Lewat 45 mnt', note: 'Jadwal pagi 07.00–10.00 · belum ada bukti', family: 'Wahyu (keponakan)', band: 61, charging: false, bpm: 84, spo2: 96, temp: 34.6 },
    { key: 'siti', name: 'Ibu Siti Rahayu', call: 'Ibu Siti', age: 71, house: 'B02', block: 'Blok B', device: 'BAND-002', cluster: 'Klaster B-1', volunteer: 'Bu Sari', status: 'ok', statusText: 'Kunjungan selesai', time: '07.42', note: 'Aman · bukti foto terverifikasi', family: 'Dewi (menantu)', band: 74, charging: false, bpm: 76, spo2: 98, temp: 34.1 },
    { key: 'aminah', name: 'Ibu Aminah', call: 'Ibu Aminah', age: 69, house: 'C07', block: 'Blok C', device: 'BAND-005', cluster: 'Klaster C-1', volunteer: 'Mas Andi', status: 'info', statusText: 'Izin bersama keluarga', time: 's.d. 30 Nov', note: 'Di rumah anak · kunjungan RT dijeda', family: 'Fajar (anak)', band: 88, charging: true, bpm: 79, spo2: 97, temp: 34.4 },
    { key: 'hendro', name: 'Opa Hendro', call: 'Opa Hendro', age: 76, house: 'C11', block: 'Blok C', device: 'BAND-004', cluster: 'Klaster C-2', volunteer: 'Pak Bambang', status: 'ok', statusText: 'Aman', time: 'Diperbarui 09.38', note: 'Gelang aktif · tidak ada keluhan', family: 'Yohanes (anak)', band: 47, charging: false, bpm: 71, spo2: 97, temp: 34.0 },
    { key: 'slamet', name: 'Pak Slamet', call: 'Pak Slamet', age: 72, house: 'B05', block: 'Blok B', device: 'BAND-006', cluster: 'Klaster B-2', volunteer: 'Bu Sari', status: 'ok', statusText: 'Aman', time: 'Diperbarui 09.35', note: 'Gelang aktif', family: 'Ani (anak)', band: 90, charging: false, bpm: 74, spo2: 98, temp: 34.3 },
    { key: 'ratna', name: 'Ibu Ratna', call: 'Ibu Ratna', age: 70, house: 'B07', block: 'Blok B', device: 'BAND-007', cluster: 'Klaster B-2', volunteer: 'Mas Andi', status: 'warn', statusText: 'Belum check-in', time: 'Lewat 38 mnt', note: 'Jadwal pagi 07.00–10.00 · belum ada bukti', family: 'Sasa (cucu)', band: 68, charging: false, bpm: 80, spo2: 97, temp: 34.5 },
    { key: 'karto', name: 'Mbah Karto', call: 'Mbah Karto', age: 78, house: 'C02', block: 'Blok C', device: 'BAND-008', cluster: 'Klaster C-1', volunteer: 'Mas Andi', status: 'warn', statusText: 'Belum check-in', time: 'Lewat 22 mnt', note: 'Jadwal pagi 07.00–10.00 · belum ada bukti', family: 'Bambang (anak)', band: 55, charging: false, bpm: 69, spo2: 96, temp: 34.2 },
    { key: 'wati', name: 'Ibu Wati', call: 'Ibu Wati', age: 67, house: 'C04', block: 'Blok C', device: 'BAND-009', cluster: 'Klaster C-1', volunteer: 'Mas Andi', status: 'ok', statusText: 'Kunjungan selesai', time: '08.05', note: 'Aman · kunjungan pagi selesai', family: 'Lina (anak)', band: 73, charging: false, bpm: 77, spo2: 98, temp: 34.2 },
    { key: 'yoso', name: 'Pak Yoso', call: 'Pak Yoso', age: 75, house: 'C09', block: 'Blok C', device: 'BAND-010', cluster: 'Klaster C-2', volunteer: 'Pak Bambang', status: 'ok', statusText: 'Aman', time: 'Diperbarui 09.33', note: 'Gelang aktif', family: 'Ari (cucu)', band: 64, charging: false, bpm: 72, spo2: 97, temp: 34.1 },
    { key: 'nur', name: 'Ibu Nur Aini', call: 'Ibu Nur', age: 70, house: 'C12', block: 'Blok C', device: 'BAND-011', cluster: 'Klaster C-2', volunteer: 'Pak Bambang', status: 'ok', statusText: 'Aman', time: 'Diperbarui 09.31', note: 'Gelang aktif', family: 'Dian (anak)', band: 79, charging: false, bpm: 75, spo2: 97, temp: 34.3 },
    { key: 'giru', name: 'Pak Giru', call: 'Pak Giru', age: 73, house: 'B11', block: 'Blok B', device: 'BAND-012', cluster: 'Klaster B-2', volunteer: 'Mas Andi', status: 'ok', statusText: 'Aman', time: 'Diperbarui 09.36', note: 'Gelang aktif', family: 'Nia (anak)', band: 57, charging: false, bpm: 73, spo2: 96, temp: 34.2 },
  ],
  clinics: [
    { block: 'Blok B', houses: ['B02', 'B05', 'B07', 'B09', 'B11', 'B14'], clusters: [{ name: 'Klaster B-1', houses: 'B02 · B09 · B14', primary: 'Bu Sari', backup: 'Mas Andi' }, { name: 'Klaster B-2', houses: 'B05 · B07 · B11', primary: 'Mas Andi', backup: 'Bu Sari' }] },
    { block: 'Blok C', houses: ['C02', 'C04', 'C07', 'C09', 'C11', 'C12'], clusters: [{ name: 'Klaster C-1', houses: 'C02 · C04 · C07', primary: 'Mas Andi', backup: 'Bu Sari' }, { name: 'Klaster C-2', houses: 'C09 · C11 · C12', primary: 'Pak Bambang', backup: 'Mas Andi' }] },
  ],
  sensor24: [66, 64, 62, 61, 63, 65, 64, 66, 70, 72, 74, 73, 75, 76, 78, 77, 75, 74, 76, 79, 80, 78, 76, 75, 77, 78, 76, 74, 73, 74, 76, 78, 77, 78, 79, 78, 77, 78, 76, 75, 74, 75, 77, 78, 79, 78, 77, 78],
  sensorSpo2: [96, 96, 97, 97, 96, 95, 96, 97, 97, 98, 97, 97, 96, 97, 98, 98, 97, 96, 97, 97, 98, 97, 97, 96, 97, 98, 98, 97, 97, 96, 97, 97, 98, 98, 97, 97, 96, 97, 97, 98, 97, 97, 96, 97, 98, 97, 97, 97],
  sensorTemp: [34.1, 34.0, 33.9, 33.9, 34.0, 34.1, 34.0, 34.1, 34.2, 34.2, 34.3, 34.2, 34.3, 34.4, 34.3, 34.2, 34.1, 34.2, 34.2, 34.3, 34.4, 34.3, 34.2, 34.2, 34.1, 34.2, 34.2, 34.3, 34.3, 34.2, 34.2, 34.1, 34.2, 34.2, 34.3, 34.2, 34.2, 34.1, 34.2, 34.2, 34.3, 34.2, 34.2, 34.1, 34.2, 34.2, 34.3, 34.2],
  history: [
    { day: 29, type: 'danger', time: '08.31', title: 'Indikasi jatuh — Pak Budi Santoso', desc: 'Benturan 3,4 g · diam 12 dtk · BPM 76 → 104. Diklaim Bu Sari 08.33.', meta: 'B14 · Bukti foto tersedia', chip: 'Ditangani', chipTone: 'warn' },
    { day: 29, type: 'ok', time: '07.42', title: 'Kunjungan pagi — Ibu Siti Rahayu', desc: 'Sadar & responsif · makanan, air, obat cukup · tidak ada keluhan baru.', meta: 'B02 · Bu Sari · Foto live', chip: 'Selesai', chipTone: 'ok' },
    { day: 29, type: 'ok', time: '07.18', title: 'Kunjungan pagi — Pak Budi Santoso', desc: 'Aman · vitals dalam rentang acuan. Bukti foto terverifikasi.', meta: 'B14 · Bu Sari · Foto live', chip: 'Selesai', chipTone: 'ok' },
    { day: 28, type: 'warn', time: '16.05', title: 'Kunjungan sore terlambat — Mbah Darmo', desc: 'Kunjungan tercatat 16.05, di luar jendela 15.30–17.30.', meta: 'B09 · Bu Sari', chip: 'Terlambat', chipTone: 'warn' },
    { day: 28, type: 'ok', time: '09.12', title: 'Gelang selesai diisi daya — Opa Hendro', desc: 'Baterai 100% · kembali aktif dan terhubung WiFi.', meta: 'C11 · BAND-004', chip: 'Perangkat', chipTone: 'info' },
    { day: 27, type: 'danger', time: '02.14', title: 'SpO₂ di bawah acuan — Ibu Ratna', desc: 'SpO₂ 92% selama 2 pembacaan. Relawan memeriksa, kondisi stabil.', meta: 'B07 · Mas Andi', chip: 'Selesai', chipTone: 'ok' },
  ],
};

const state = {
  loginRole: 'rt',
  rtFilter: 'semua',
  volFilter: 'semua',
  famFilter: 'semua',
  dateIndex: 2,
  checkin: { conscious: true, needs: true, noComplaint: true, status: 'aman' },
  consent: { data: false, sensor: false, photo: false, nonDiagnostic: false },
  noPhotoReason: '',
  sensorTab: '24j',
  permissions: { notif: true, siren: true },
  sharedMode: true,
  familyElder: 'budi',
};

/* ------------------------------------------------------------------ Helpers */
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const cx = (...a) => a.filter(Boolean).join(' ');
const initials = (name) => name.replace(/^(Pak|Bu|Ibu|Mas|Mbah|Opa)\s+/i, '').split(' ').slice(0, 2).map((p) => p[0]).join('').toUpperCase();

function avatar(name, tone = '', size = '') {
  return `<div class="avatar ${tone} ${size}" aria-hidden="true">${esc(initials(name))}</div>`;
}
function chip(text, tone = '', iconName = '') {
  return `<span class="chip ${tone ? 'chip-' + tone : ''}">${iconName ? ic(iconName, 13) : ''}${esc(text)}</span>`;
}
function statusChip(status, label) {
  const map = { ok: ['ok', 'check-circle'], success: ['success', 'check-circle'], warn: ['warn', 'clock'], danger: ['danger', 'alert-triangle'], info: ['info', 'info'], neutral: ['', 'circle'] };
  const [tone, iconName] = map[status] || map.neutral;
  return chip(label, tone, iconName);
}

function topbar({ title, sub, back = true, right = '', backTo, dark = false, action = 'back' }) {
  return `<header class="appbar" style="background:transparent">
    ${back ? `<button class="iconbtn ${dark ? 'on-dark' : ''}" data-act="${action}" ${backTo ? `data-target="${backTo}"` : ''} aria-label="Kembali">${ic('arrow-left')}</button>` : ''}
    <div class="grow">
      <div class="appbar-title" style="${dark ? 'color:#fff' : ''}">${esc(title)}</div>
      ${sub ? `<div class="appbar-sub" style="${dark ? 'color:#94a3b8' : ''}">${esc(sub)}</div>` : ''}
    </div>
    ${right ? `<div class="appbar-actions">${right}</div>` : ''}
  </header>`;
}

function bellBtn(count = 3, dark = false) {
  return `<button class="iconbtn ${dark ? 'on-dark' : ''} bordered" data-act="go" data-target="rt-followup" aria-label="Notifikasi, ${count} baru">${ic('bell')}<span class="badge-dot">${count}</span></button>`;
}

const NAVS = {
  rt: [
    { id: 'rt-home', label: 'Beranda', icon: 'home' },
    { id: 'rt-area', label: 'Wilayah', icon: 'map' },
    { id: 'rt-history', label: 'Riwayat', icon: 'history' },
    { id: 'rt-settings', label: 'Atur', icon: 'settings' },
  ],
  vol: [
    { id: 'vol-home', label: 'Beranda', icon: 'home' },
    { id: 'vol-shift', label: 'Piket', icon: 'calendar' },
    { id: 'vol-history', label: 'Riwayat', icon: 'history' },
    { id: 'vol-profile', label: 'Atur', icon: 'settings' },
  ],
  fam: [
    { id: 'fam-home', label: 'Beranda', icon: 'home' },
    { id: 'fam-history', label: 'Riwayat', icon: 'history' },
    { id: 'fam-alerts', label: 'Peringatan', icon: 'bell' },
    { id: 'fam-settings', label: 'Pengaturan', icon: 'settings' },
  ],
};
function bottomNav(role, active) {
  return `<nav class="bottomnav" aria-label="Navigasi utama">${NAVS[role].map((n) => `
    <button class="navitem ${active === n.id ? 'active' : ''}" data-act="tab" data-target="${n.id}" ${active === n.id ? 'aria-current="page"' : ''}>
      ${ic(n.icon)}<span>${n.label}</span>
    </button>`).join('')}</nav>`;
}

function page({ body, dock = '', nav = null, active = '', dark = false, cls = '', flush = false, top = '' }) {
  return `<div class="screen ${dark ? 'dark' : ''} ${cls}">
    ${top}
    <div class="scroll ${flush ? 'flush' : ''}">${body}</div>
    ${dock ? `<div class="dock">${dock}</div>` : ''}
    ${nav ? bottomNav(nav, active) : ''}
  </div>`;
}

function sectionHead(title, linkText, target, iconName = 'chevron-right') {
  return `<div class="section-title"><h3>${esc(title)}</h3>${linkText ? `<button class="link" data-act="${target ? 'go' : 'noop'}" ${target ? `data-target="${target}"` : ''}>${esc(linkText)}${ic(iconName)}</button>` : ''}</div>`;
}

function kv(k, v) { return `<div class="kv"><span class="k">${esc(k)}</span><span class="v">${v}</span></div>`; }

/* ------------------------------------------------------------------ Charts */
function smoothPath(pts) {
  if (!pts.length) return '';
  let d = `M${pts[0][0]},${pts[0][1]}`;
  for (let i = 0; i < pts.length - 1; i++) {
    const [x0, y0] = pts[i];
    const [x1, y1] = pts[i + 1];
    const mx = (x0 + x1) / 2;
    d += ` C${mx},${y0} ${mx},${y1} ${x1},${y1}`;
  }
  return d;
}

function lineChart({ data, labels, w = 330, h = 120, min, max, color = '#059669', fill = true, id = 'a', unit = '', threshold, thresholdLabel }) {
  const padX = 2, padTop = 12, padBottom = 20;
  const lo = min ?? Math.min(...data) - 3;
  const hi = max ?? Math.max(...data) + 3;
  const span = Math.max(hi - lo, 1);
  const iw = w - padX * 2;
  const ih = h - padTop - padBottom;
  const pts = data.map((v, i) => [padX + (i / (data.length - 1)) * iw, padTop + (1 - (v - lo) / span) * ih]);
  const line = smoothPath(pts);
  const area = `${line} L${pts[pts.length - 1][0]},${h - padBottom} L${pts[0][0]},${h - padBottom} Z`;
  const last = pts[pts.length - 1];
  const th = threshold != null ? padTop + (1 - (threshold - lo) / span) * ih : null;
  const grid = [0, 0.25, 0.5, 0.75, 1].map((p) => `<line class="grid" x1="${padX}" y1="${padTop + p * ih}" x2="${w - padX}" y2="${padTop + p * ih}"/>`).join('');
  const axis = (labels || []).map((l, i) => `<text class="axis" x="${padX + (i / Math.max(labels.length - 1, 1)) * iw}" y="${h - 5}" text-anchor="${i === 0 ? 'start' : i === labels.length - 1 ? 'end' : 'middle'}">${esc(l)}</text>`).join('');
  const grad = `<defs><linearGradient id="g-${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="${color}" stop-opacity=".18"/><stop offset="100%" stop-color="${color}" stop-opacity="0"/></linearGradient></defs>`;
  return `<svg class="chart" viewBox="0 0 ${w} ${h}" role="img" aria-label="Grafik tren ${esc(unit || 'sensor')}">
    ${grad}${grid}
    ${th != null ? `<line x1="${padX}" x2="${w - padX}" y1="${th}" y2="${th}" stroke="#f59e0b" stroke-width="1" stroke-dasharray="3 3"/><text class="chart-badge" x="${w - padX}" y="${th - 4}" text-anchor="end">${esc(thresholdLabel || '')}</text>` : ''}
    ${fill ? `<path d="${area}" fill="url(#g-${id})"/>` : ''}
    <path class="chart-line" d="${line}" style="stroke:${color}"/>
    ${axis}
    <circle class="chart-dot" cx="${last[0]}" cy="${last[1]}" r="3.5" style="stroke:${color}"/>
  </svg>`;
}

function photoProof({ subject = 'Pak Budi · Rumah B14', time = 'Hari ini · 07.42', tall = false, small = false, label = 'LIVE' } = {}) {
  return `<div class="photo ${tall ? 'tall' : ''} ${small ? 'small' : ''}" role="img" aria-label="Bukti foto kunjungan ${esc(subject)}">
    <span class="p-tag">${ic('camera', 11)} ${label}</span>
    <div class="p-subject">${ic('user')}<span>${esc(subject)}</span></div>
    <span class="p-time">${esc(time)}</span>
  </div>`;
}

/* ------------------------------------------------------------------ Overlay / toast */
const overlayHost = () => document.getElementById('overlayHost');
function openSheet(html, { center = false, onClose } = {}) {
  overlayHost().innerHTML = `<div class="overlay ${center ? 'center' : ''}" data-overlay>
    ${center ? html : `<div class="sheet">${html}</div>`}
  </div>`;
  overlayHost().querySelector('[data-overlay]').addEventListener('click', (e) => {
    if (e.target === e.currentTarget) closeOverlay();
  });
  overlayHost()._onClose = onClose;
}
function closeOverlay() {
  const host = overlayHost();
  if (host._onClose) { const f = host._onClose; host._onClose = null; f(); }
  host.innerHTML = '';
}
function confirmDialog({ icon = 'alert-triangle', tone = 'warn', title, desc, confirm = 'Ya, lanjutkan', cancel = 'Batal', action = 'confirm-ok', danger = false }) {
  const tones = { warn: 'background:#fffbeb;color:#b45309', danger: 'background:#fef2f2;color:#b91c1c', info: 'background:#f0f9ff;color:#0369a1', emerald: 'background:#ecfdf5;color:#047857' };
  openSheet(`<div class="dialog">
    <div class="ic" style="${tones[tone]}">${ic(icon)}</div>
    <h3>${esc(title)}</h3>
    <p>${desc}</p>
    <div class="actions">
      <button class="btn btn-outline" style="height:44px" data-act="close-overlay">${esc(cancel)}</button>
      <button class="btn ${danger ? 'btn-danger' : 'btn-primary'}" style="height:44px" data-act="${action}">${esc(confirm)}</button>
    </div>
  </div>`, { center: true });
}
function toast(msg, type = 'ok') {
  const host = document.getElementById('toastHost');
  const el = document.createElement('div');
  el.className = 'toast ' + (type === 'warn' ? 'warn' : '');
  el.innerHTML = `${ic(type === 'warn' ? 'alert-triangle' : type === 'info' ? 'info' : 'check-circle')}<span>${esc(msg)}</span>`;
  host.appendChild(el);
  setTimeout(() => { el.style.opacity = '0'; el.style.transform = 'translateY(6px)'; el.style.transition = 'all .25s'; }, 2400);
  setTimeout(() => el.remove(), 2750);
}

/* ------------------------------------------------------------------ Router */
const Screens = {};
let stack = [];
let currentId = null;

function reg(id, render, meta = {}) {
  Screens[id] = { render, ...meta };
}
function go(id, params = {}) {
  if (!Screens[id]) { console.warn('Missing screen', id); return; }
  stack.push({ id, params });
  paint();
}
function resetTo(id, params = {}) {
  stack = [{ id, params }];
  paint();
}
function back(fallback = 'splash') {
  if (stack.length > 1) { stack.pop(); paint(); return; }
  if (currentId !== fallback) resetTo(fallback);
}
function paint() {
  const entry = stack[stack.length - 1];
  if (!entry) return;
  const meta = Screens[entry.id];
  currentId = entry.id;
  const app = document.getElementById('app');
  app.innerHTML = meta.render(entry.params || {});
  const dark = typeof meta.dark === 'function' ? meta.dark(entry.params || {}) : !!meta.dark;
  document.getElementById('statusbar').classList.toggle('on-dark', dark);
  document.getElementById('homebar').classList.toggle('on-dark', dark);
  const sc = app.querySelector('.scroll');
  if (sc) sc.scrollTop = 0;
  updateIndex(entry.id);
  window.__params = entry.params || {};
}
function updateIndex(id) {
  document.querySelectorAll('.index-link').forEach((el) => el.classList.toggle('active', el.dataset.target === id));
  const active = document.querySelector('.index-link.active');
  if (active) active.scrollIntoView({ block: 'nearest' });
}

/* ------------------------------------------------------------------ Actions */
const Actions = {
  back: () => back(),
  tab: (d) => resetTo(d.target),
  go: (d) => go(d.target, d.params ? JSON.parse(d.params) : {}),
  replace: (d) => resetTo(d.target),
  'close-overlay': () => closeOverlay(),
  noop: () => {},
  toast: (d) => toast(d.msg || 'Tersimpan', d.type || 'ok'),
  'toast-back': () => { closeOverlay(); toast('Perubahan disimpan'); back(); },
  copy: async (d) => {
    const text = d.text || '';
    try { await navigator.clipboard.writeText(text); toast('Kode disalin'); }
    catch { toast('Kode: ' + text, 'info'); }
  },
  'confirm-ok': () => { closeOverlay(); toast('Tindakan dikonfirmasi'); },
  export: (d) => {
    const format = d.format || 'PDF';
    toast(`Menyiapkan ${format}…`, 'info');
    setTimeout(() => toast(`Berhasil diunduh · ${format}`), 1400);
  },
  'shift-day': (d) => { state.shiftDay = d.day; paint(); },
  'date-pick': (d) => { state.dateIndex = Number(d.index); paint(); },
  'rt-filter': (d) => { state.rtFilter = d.filter; paint(); },
  'vol-filter': (d) => { state.volFilter = d.filter; paint(); },
  'fam-filter': (d) => { state.famFilter = d.filter; paint(); },
  'sensor-tab': (d) => { state.sensorTab = d.tab; paint(); },
  'toggle-consent': (d) => {
    state.consent[d.key] = !state.consent[d.key];
    paint();
  },
  'toggle-checkin': (d) => {
    state.checkin[d.key] = !state.checkin[d.key];
    paint();
  },
  'set-checkin': (d) => {
    state.checkin.status = d.status;
    paint();
  },
  'no-photo-reason': (d) => { state.noPhotoReason = d.reason; paint(); },
};

document.addEventListener('click', (e) => {
  const el = e.target.closest('[data-act]');
  if (!el) return;
  const fn = Actions[el.dataset.act];
  if (!fn) return;
  e.preventDefault();
  fn(el.dataset, el, e);
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') closeOverlay();
});

/* ------------------------------------------------------------------ Index */
const INDEX = [
  { group: 'Masuk', items: [['splash', 'Splash'], ['login', 'Login tiga peran'], ['login-states', 'State login & kode']] },
  { group: 'Ketua RT / Kader', items: [['rt-home', 'Beranda — Pantauan RT'], ['rt-area', 'Wilayah'], ['rt-team', 'Tim relawan'], ['rt-team-add', 'Tambah relawan'], ['rt-blocks', 'Blok & jadwal'], ['rt-history', 'Riwayat wilayah'], ['rt-followup', 'Tindak lanjut kasus'], ['rt-settings', 'Pengaturan wilayah'], ['rt-register-1', 'Daftar lansia · 1 Profil'], ['rt-register-2', 'Daftar lansia · 2 Persetujuan'], ['rt-register-3', 'Daftar lansia · 3 Pairing'], ['rt-register-4', 'Daftar lansia · 4 WiFi'], ['rt-register-success', 'Aktivasi sukses']] },
  { group: 'Relawan', items: [['vol-home', 'Beranda relawan'], ['vol-shift', 'Jadwal piket'], ['vol-permission', 'Izin berhalangan'], ['vol-history', 'Riwayat kunjungan'], ['vol-alerts', 'Peringatan & tugas'], ['vol-profile', 'Profil & nada alarm'], ['vol-checkin', 'Check-in kunjungan'], ['vol-camera', 'Kamera live'], ['vol-preview', 'Preview & kirim'], ['vol-nophoto', 'Laporan tanpa foto'], ['vol-success', 'Kunjungan terkirim'], ['vol-emergency', 'Alarm darurat'], ['vol-claimed', 'Sedang ditangani'], ['vol-close', 'Tutup kasus']] },
  { group: 'Keluarga / Wali', items: [['fam-home', 'Beranda monitoring'], ['fam-history', 'Riwayat harian'], ['fam-alerts', 'Pusat peringatan'], ['fam-settings', 'Pengaturan keluarga'], ['fam-shared', 'Mode bersama keluarga'], ['fam-offline', 'Gelang terputus'], ['fam-sensor', 'Detail indikator'], ['fam-proof', 'Bukti foto kunjungan'], ['fam-safe', 'Batas aman sensor'], ['fam-contacts', 'Kontak & jam tenang'], ['fam-device', 'Perangkat & privasi'], ['fam-dispatch-1', 'Dispatch · mencari relawan'], ['fam-dispatch-2', 'Dispatch · relawan menuju'], ['fam-dispatch-3', 'Dispatch · selesai']] },
  { group: 'Sistem', items: [['components', 'Komponen & state'], ['edge-cases', 'Edge case wajib']] },
];

function initIndex() {
  const nav = document.getElementById('indexNav');
  nav.innerHTML = INDEX.map((g) => `<div class="index-group"><div class="g">${esc(g.group)}</div>${g.items.map(([id, label], i) => `<button class="index-link" data-target="${id}"><span class="n">${String(i + 1).padStart(2, '0')}</span>${esc(label)}</button>`).join('')}</div>`).join('');
  nav.addEventListener('click', (e) => {
    const b = e.target.closest('.index-link');
    if (!b) return;
    resetTo(b.dataset.target);
    document.getElementById('index').classList.remove('open');
  });
  document.getElementById('indexToggle').addEventListener('click', () => document.getElementById('index').classList.toggle('open'));
  document.querySelectorAll('[data-icon]').forEach((el) => { el.innerHTML = ic(el.dataset.icon); });
}

function initRouter() {
  resetTo('splash');
  fitDevice();
  window.addEventListener('resize', fitDevice);
}
function fitDevice() {
  const wrap = document.getElementById('deviceWrap');
  if (!wrap) return;
  if (window.innerWidth <= 520) { wrap.style.zoom = ''; return; }
  const side = window.innerWidth > 1180 ? 288 : 0;
  const z = Math.min(1, (window.innerHeight - 120) / 874, (window.innerWidth - side - 72) / 402);
  wrap.style.zoom = Math.max(0.55, z);
}
