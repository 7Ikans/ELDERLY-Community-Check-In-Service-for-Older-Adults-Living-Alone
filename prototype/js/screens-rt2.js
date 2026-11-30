/* ==========================================================================
   Ketua RT — Riwayat, Tindak lanjut, Pengaturan, Pendaftaran lansia
   ========================================================================== */

/* ------------------------------------------------------------------ Riwayat */
const HIST_DAYS = [
  { d: 23, wd: 'Sen', label: '23' }, { d: 24, wd: 'Sel', label: '24' }, { d: 25, wd: 'Rab', label: '25' },
  { d: 26, wd: 'Kam', label: '26' }, { d: 27, wd: 'Jum', label: '27' }, { d: 28, wd: 'Sab', label: '28' },
  { d: 29, wd: 'Min', label: '29', today: true },
];

function historyItem(h) {
  const icon = h.type === 'danger' ? 'alert-triangle' : h.type === 'warn' ? 'clock' : h.type === 'ok' ? 'check-circle' : 'info';
  const bg = h.type === 'danger' ? '#fef2f2' : h.type === 'warn' ? '#fffbeb' : h.type === 'ok' ? '#ecfdf5' : '#f0f9ff';
  const fg = h.type === 'danger' ? '#dc2626' : h.type === 'warn' ? '#b45309' : h.type === 'ok' ? '#047857' : '#0369a1';
  return `<div style="padding:13px 14px;border-bottom:1px solid #f1f5f9;display:flex;gap:11px;align-items:flex-start">
    <div class="rule"><div class="ic" style="background:${bg};color:${fg};width:32px;height:32px;border-radius:9px">${ic(icon, 16)}</div></div>
    <div class="grow">
      <div class="row between" style="gap:6px"><span class="tl-time">${esc(h.time)}</span>${chip(h.chip, h.chipTone)}</div>
      <div class="tl-title" style="margin-top:2px">${esc(h.title)}</div>
      <div class="tl-desc">${esc(h.desc)}</div>
      <div class="row mt-8" style="gap:6px">
        <span class="caption">${esc(h.meta)}</span>
        ${h.type !== 'warn' ? `<button class="link ml-auto" style="font-size:11px" data-act="toast" data-msg="Membuka bukti kunjungan">${ic('image', 13)} Bukti</button>` : ''}
      </div>
    </div>
  </div>`;
}

function rtHistory() {
  const day = HIST_DAYS[state.dateIndex] || HIST_DAYS[6];
  const all = DB.history.filter((h) => h.day === day.d);
  const filtered = all.filter((h) => {
    if (state.rtFilter === 'darurat') return h.type === 'danger';
    if (state.rtFilter === 'kunjungan') return h.type !== 'danger';
    return true;
  });
  const darurat = filtered.filter((h) => h.type === 'danger');
  const visits = filtered.filter((h) => h.type !== 'danger');

  return page({
    top: topbar({ title: 'Riwayat wilayah', sub: 'RT 04 / RW 02 · 29 Nov 2026', right: `<button class="iconbtn bordered" data-act="calendar-sheet" aria-label="Pilih tanggal">${ic('calendar')}</button>` }),
    body: `
      <div class="row between mb-8">
        <div class="caption strong">Pilih tanggal</div>
        <div class="caption">7 hari terakhir</div>
      </div>
      <div class="date-strip">
        ${HIST_DAYS.map((d, i) => `<button class="date-chip ${i === state.dateIndex ? 'active' : ''}" data-act="date-pick" data-index="${i}">
          <span class="d">${d.wd}</span><span class="n">${d.label}</span><span class="m">Nov</span>
          ${DB.history.some((h) => h.day === d.d) ? `<span class="mark ${DB.history.some((h) => h.day === d.d && h.type === 'danger') ? 'danger' : ''}"></span>` : ''}
        </button>`).join('')}
      </div>

      <div class="filter-row mt-12">
        ${[['semua', 'Semua'], ['darurat', 'Darurat'], ['kunjungan', 'Kunjungan rutin']].map(([k, l]) => `<button class="filter ${state.rtFilter === k ? 'active' : ''}" data-act="rt-filter" data-filter="${k}">${l}</button>`).join('')}
      </div>

      <div class="card tight mt-12">
        <div class="row between">
          <div class="row" style="gap:16px">
            <div><div class="caption">Kunjungan</div><div class="strong">11</div></div>
            <div><div class="caption">Darurat</div><div class="strong" style="color:#b91c1c">1</div></div>
            <div><div class="caption">Terlambat</div><div class="strong" style="color:#b45309">2</div></div>
          </div>
          <div class="row" style="gap:5px">
            <button class="btn btn-xs btn-outline" data-act="export" data-format="PDF">${ic('download', 13)} PDF</button>
            <button class="btn btn-xs btn-outline" data-act="export" data-format="CSV">CSV</button>
          </div>
        </div>
      </div>

      ${filtered.length === 0 ? `
        <div class="card mt-12">
          <div class="empty">
            <div class="ic">${ic('calendar')}</div>
            <h3>Belum ada catatan</h3>
            <p>Tidak ada kejadian pada ${day.d} November untuk filter ini.<br>Akses arsip lama melalui ekspor laporan.</p>
            <button class="btn btn-outline btn-sm mt-12" data-act="export" data-format="PDF">${ic('download', 14)} Unduh arsip</button>
          </div>
        </div>
      ` : `
        ${darurat.length ? `<div class="section-title"><h3>Darurat</h3><span class="caption">${darurat.length} kejadian</span></div>
          <div class="card" style="padding:0;overflow:hidden">${darurat.map(historyItem).join('')}</div>` : ''}
        ${visits.length ? `<div class="section-title"><h3>Kunjungan</h3><span class="caption">${visits.length} catatan</span></div>
          <div class="card" style="padding:0;overflow:hidden">${visits.map(historyItem).join('')}</div>` : ''}
      `}

      <div class="alert neutral mt-16">${ic('lock')}<div><span class="t">Riwayat hanya untuk wilayah Anda.</span> Foto tersimpan 7 hari dan otomatis terhapus setelahnya.</div></div>
    `,
    nav: 'rt', active: 'rt-history',
  });
}
reg('rt-history', rtHistory);

/* ------------------------------------------------------------------ Tindak lanjut */
function rtFollowup() {
  return page({
    top: topbar({ title: 'Tindak lanjut', sub: '3 kasus perlu perhatian', right: `<button class="iconbtn bordered" data-act="refresh" aria-label="Muat ulang">${ic('refresh')}</button>` }),
    body: `
      <div class="alert danger">
        ${ic('alert-triangle')}
        <div class="grow"><span class="t">Prioritaskan darurat.</span> Kasus rutin dan perangkat dapat menunggu hingga penanganan selesai.</div>
      </div>

      <div class="card danger-soft mt-12">
        <div class="row between">
          <div class="row" style="gap:6px">${chip('Darurat · ditangani', 'danger', 'alert-triangle')}<span class="dot danger pulse"></span></div>
          <span class="caption mono">12 mnt berjalan</span>
        </div>
        <div class="row top mt-12">
          <div class="avatar rose">BS</div>
          <div class="grow">
            <div class="elder-name">Pak Budi Santoso</div>
            <div class="elder-meta">Rumah B14 · 68 th · Klaster B-1</div>
          </div>
        </div>
        <div class="elder-desc"><b style="color:#b91c1c">Kemungkinan jatuh</b> · benturan 3,4 g · diam 12 dtk · BPM 76 → 104.<br>Diklaim Bu Sari 08.33, sedang menuju rumah.</div>
        <div class="row mt-8" style="gap:6px"><span class="caption">${ic('user-check', 14)} Bu Sari Rahmawati</span><span class="caption">·</span><span class="caption">Keluarga dapat melihat perkembangan</span></div>
        <div class="grid-2 mt-12">
          <button class="btn btn-sm btn-danger" data-act="call-volunteer">${ic('phone', 14)} Hubungi relawan</button>
          <button class="btn btn-sm btn-outline" data-act="call-family">${ic('heart', 14)} Hubungi keluarga</button>
          <button class="btn btn-sm btn-soft danger" data-act="redirect-case">${ic('route', 14)} Alihkan ke cadangan</button>
          <button class="btn btn-sm btn-outline" data-act="toast" data-msg="Membuka detail penanganan">${ic('eye', 14)} Lihat penanganan</button>
        </div>
      </div>

      <div class="section-title"><h3>Kunjungan terlambat</h3><span class="caption">3 lansia</span></div>

      <div class="card warn-soft">
        <div class="row between">
          <div class="row" style="gap:6px">${chip('Terlambat 45 mnt', 'warn', 'clock')}</div>
          <span class="caption">Batas 10.00</span>
        </div>
        <div class="row top mt-12">
          <div class="avatar amber">MD</div>
          <div class="grow"><div class="elder-name">Mbah Darmo</div><div class="elder-meta">Rumah B09 · 74 th · Bu Sari</div></div>
        </div>
        <div class="elder-desc">Belum ada check-in pagi. Sensor terakhir aktif 09.38, tidak ada indikasi darurat.</div>
        <div class="row mt-12" style="gap:6px">
          <button class="btn btn-sm btn-primary" data-act="remind-volunteer">${ic('bell-ring', 14)} Ingatkan relawan</button>
          <button class="btn btn-sm btn-outline" data-act="redirect-case">${ic('route', 14)} Alihkan</button>
        </div>
      </div>

      <div class="card mt-8">
        <div class="row between"><div class="row" style="gap:6px">${chip('Terlambat 38 mnt', 'warn', 'clock')}</div><span class="caption">Batas 10.00</span></div>
        <div class="row top mt-8">
          <div class="avatar amber">IR</div>
          <div class="grow"><div class="row between"><div class="elder-name">Ibu Ratna</div><span class="caption">B07</span></div><div class="elder-meta">70 th · Mas Andi</div></div>
        </div>
        <button class="link mt-8" data-act="remind-volunteer" style="font-size:12px">${ic('bell-ring', 14)} Ingatkan Mas Andi</button>
      </div>

      <div class="section-title"><h3>Perangkat &amp; izin</h3><span class="caption">2 info</span></div>
      <div class="card info-soft">
        <div class="row">
          <div class="avatar slate">${ic('band', 20)}</div>
          <div class="grow"><div class="strong" style="font-size:13.5px">Gelang Opa Hendro sedang diisi daya</div><div class="caption">C11 · BAND-004 · baterai 47% → 100%</div></div>
          ${chip('Perangkat', 'info', 'battery-charging')}
        </div>
        <button class="link mt-8" data-act="toast" data-msg="Detail perangkat dibuka" style="font-size:12px">Lihat perangkat ${ic('chevron-right', 13)}</button>
      </div>
      <div class="card mt-8">
        <div class="row">
          <div class="avatar slate">${ic('map-pin', 19)}</div>
          <div class="grow"><div class="strong" style="font-size:13.5px">Ibu Aminah izin bersama keluarga</div><div class="caption">C07 · kembali 30 Nov · kunjungan dijeda</div></div>
          ${chip('Izin', 'info', 'calendar')}
        </div>
        <button class="link mt-8" data-act="toast" data-msg="Melihat detail izin" style="font-size:12px">Lihat izin ${ic('chevron-right', 13)}</button>
      </div>

      <div class="alert neutral mt-16">${ic('info')}<div>Menutup kasus darurat dari sisi relawan akan memperbarui status di Beranda RT, keluarga, dan riwayat secara otomatis.</div></div>
    `,
    nav: 'rt', active: 'rt-home',
  });
}
reg('rt-followup', rtFollowup);

/* ------------------------------------------------------------------ Pengaturan */
function rtSettings() {
  return page({
    top: topbar({ title: 'Pengaturan wilayah', sub: 'RT 04 / RW 02' }),
    body: `
      <div class="card">
        <div class="row">
          <div class="brand-mark" style="width:46px;height:46px;border-radius:14px">${ic('home', 22)}</div>
          <div class="grow"><div class="h3">RT 04 / RW 02</div><div class="caption">Kelurahan Srodol Wetan</div></div>
          ${chip('Terverifikasi', 'ok', 'badge-check')}
        </div>
        <div class="divider"></div>
        ${kv('Ketua RT', 'Pak Hendra')}
        ${kv('Nomor WhatsApp', '+62 812-3456-7890')}
        ${kv('Lansia terdaftar', '12 orang')}
        ${kv('Relawan', '2 aktif · 1 menunggu')}
      </div>

      <div class="card">
        <div class="row between"><div class="h3">Kode undangan warga</div>${chip('Aktif', 'ok', 'check')}</div>
        <div class="caption mt-4">Dibagikan ke warga yang akan mendaftar lansia atau menjadi relawan.</div>
        <div class="copy-row mt-12">
          <span class="code">SRD-RT04-2X9</span>
          <button class="btn btn-xs btn-soft emerald" data-act="copy" data-text="SRD-RT04-2X9">${ic('copy', 13)} Salin</button>
        </div>
        <div class="row between mt-12">
          <span class="caption">Berlaku sampai 31 Des 2026</span>
          <button class="link" data-act="toast" data-msg="Kode undangan baru dibuat" style="font-size:12px">Ganti kode</button>
        </div>
      </div>

      <div class="card">
        <div class="row between"><div class="h3">Batas waktu klaim</div><span class="mono strong" style="font-size:13px">3 menit</span></div>
        <div class="caption mt-4">Waktu relawan utama mengklaim alarm sebelum dialihkan.</div>
        <div class="seg mt-12">
          ${['1 mnt', '3 mnt', '5 mnt'].map((t) => `<button class="${t.startsWith('3') ? 'active' : ''}" data-act="toast" data-msg="Batas klaim: ${t}">${t}</button>`).join('')}
        </div>
        <div class="alert info mt-12">${ic('route')}<div>Jika tidak diklaim, tugas otomatis dialihkan ke relawan cadangan, lalu Ketua RT. Keluarga tetap melihat status.</div></div>
      </div>

      <div class="list mt-12">
        <div class="list-caption">Wilayah</div>
        <button class="list-item" data-act="go" data-target="rt-team">${ic('users', 18)}<span class="grow small strong">Tim relawan</span><span class="caption">3 orang</span><span class="chev">${ic('chevron-right')}</span></button>
        <button class="list-item" data-act="go" data-target="rt-blocks">${ic('route', 18)}<span class="grow small strong">Blok &amp; jadwal kunjungan</span><span class="chev">${ic('chevron-right')}</span></button>
        <button class="list-item" data-act="go" data-target="rt-area">${ic('map', 18)}<span class="grow small strong">Pembagian mikro-klaster</span><span class="chev">${ic('chevron-right')}</span></button>
      </div>

      <div class="list mt-12">
        <div class="list-caption">Keamanan &amp; bantuan</div>
        <button class="list-item" data-act="toast" data-msg="Pusat bantuan dibuka">${ic('help-circle', 18)}<span class="grow small strong">Pusat bantuan</span><span class="chev">${ic('chevron-right')}</span></button>
        <button class="list-item" data-act="toast" data-msg="Kebijakan privasi dibuka">${ic('shield', 18)}<span class="grow small strong">Kebijakan privasi &amp; retensi</span><span class="chev">${ic('chevron-right')}</span></button>
        <button class="list-item" data-act="logout">${ic('log-out', 18)}<span class="grow small strong" style="color:#b91c1c">Keluar akun</span><span class="chev">${ic('chevron-right')}</span></button>
      </div>

      <div class="center mt-16"><div class="caption">Elderly v1.0 · Prototipe komunitas</div><div class="caption" style="margin-top:2px">Bukan alat diagnosis medis</div></div>
    `,
    nav: 'rt', active: 'rt-settings',
  });
}
reg('rt-settings', rtSettings);

/* ------------------------------------------------------------------ Pendaftaran */
function regProgress(step) {
  const titles = ['Profil lansia', 'Persetujuan', 'Pairing gelang', 'Koneksi WiFi'];
  return `<div style="margin: 2px 0 16px">
    <div class="row between">
      <div class="eyebrow">Pendaftaran lansia</div>
      <div class="caption">Langkah ${step} dari 4</div>
    </div>
    <div class="steps mt-8">${[1, 2, 3, 4].map((i) => `<i class="${i < step ? 'done' : i === step ? 'active' : ''}"></i>`).join('')}</div>
    <div class="h2 mt-12">${titles[step - 1]}</div>
  </div>`;
}

function registerTop(step) {
  return topbar({
    title: 'Daftar lansia',
    sub: 'Data untuk penjagaan komunitas',
    action: 'reg-back',
    right: `<button class="iconbtn" data-act="close-register" aria-label="Batalkan pendaftaran">${ic('x')}</button>`,
  });
}

function rtRegister1() {
  state.regConditions = state.regConditions || ['Darah tinggi', 'Risiko jatuh'];
  const conds = ['Darah tinggi', 'Risiko jatuh', 'Diabetes', 'Asma', 'Demensia', 'Kendala mobilitas'];
  return page({
    top: registerTop(1),
    body: `
      ${regProgress(1)}
      <div class="alert info mb-16">${ic('lock')}<div>Data hanya digunakan oleh relawan dan keluarga yang berwenang di wilayah ini.</div></div>

      <div class="card">
        <div class="field">
          <label class="label">Nama panggilan <span class="opt">Tampil di kartu relawan</span></label>
          <div class="input-wrap">${ic('user')}<input value="Ibu Nur" placeholder="Contoh: Pak Budi" /></div>
        </div>
        <div class="field">
          <label class="label">Nama lengkap</label>
          <div class="input-wrap"><input value="Nur Aini" placeholder="Sesuai KTP" /></div>
        </div>
        <div class="grid-2">
          <div class="field">
            <label class="label">Usia</label>
            <div class="input-wrap"><input inputmode="numeric" value="70" /><span class="suffix">tahun</span></div>
          </div>
          <div class="field">
            <label class="label">Nomor rumah</label>
            <div class="input-wrap">${ic('home')}<input value="C12" /></div>
          </div>
        </div>
        <div class="field">
          <label class="label">RT / blok</label>
          <div class="input-wrap">${ic('map')}<select><option>RT 04 · Blok C</option><option>RT 04 · Blok B</option></select>${ic('chevron-down', 16)}</div>
        </div>
        <div class="field">
          <label class="label">Mikro-klaster</label>
          <div class="input-wrap">${ic('route')}<select><option>Klaster C-2 · C09 · C11 · C12</option><option>Klaster C-1 · C02 · C04 · C07</option></select>${ic('chevron-down', 16)}</div>
        </div>
        <div class="field">
          <label class="label">Relawan penanggung jawab</label>
          <div class="input-wrap">${ic('users')}<select><option>Mas Andi Pratama · cadangan aktif</option><option>Pak Bambang Sutrisno · menunggu verifikasi</option></select>${ic('chevron-down', 16)}</div>
          <div class="field-hint">${ic('info')} Relawan menerima jadwal kunjungan dan alarm untuk klaster ini.</div>
        </div>
      </div>

      <div class="card mt-12">
        <div class="label">Catatan kondisi <span class="opt">Opsional</span></div>
        <div class="caption mb-8">Dibagikan hanya kepada relawan &amp; keluarga. Bukan diagnosis.</div>
        <div class="row wrap" style="gap:6px">
          ${conds.map((c) => `<button class="chip ${state.regConditions.includes(c) ? 'chip-navy' : 'chip-outline'}" style="padding:7px 10px;font-size:11.5px" data-act="reg-condition" data-cond="${c}">${state.regConditions.includes(c) ? ic('check', 12) : ''}${c}</button>`).join('')}
        </div>
        <div class="field mt-12" style="margin-bottom:0">
          <label class="label">Petunjuk akses darurat ke rumah</label>
          <textarea class="plain" placeholder="Contoh: kunci cadangan di pot bunga, gang masuk dari pos ronda">Rumah cat hijau, gang masuk dari pos ronda. Kunci cadangan di kotak pos.</textarea>
        </div>
      </div>
    `,
    dock: `<button class="btn btn-primary" data-act="go" data-target="rt-register-2">Lanjut ke persetujuan ${ic('arrow-right')}</button>`,
  });
}
reg('rt-register-1', rtRegister1);

function rtRegister2() {
  const keys = [
    ['data', 'Enkripsi data pribadi', 'Data disimpan terenkripsi dan hanya dapat diakses sesuai peran.'],
    ['sensor', 'Pemantauan sensor smartband', 'Denyut, SpO₂, suhu kulit, dan gerakan dipantau 24/7 untuk peringatan dini.'],
    ['photo', 'Bukti foto kunjungan', 'Foto diambil langsung dari kamera, bukan galeri, dan hanya untuk pihak berwenang.'],
    ['nonDiagnostic', 'Bukan alat diagnosis medis', 'Saya memahami Elderly bukan pengganti dokter atau layanan darurat.'],
  ];
  const all = keys.every(([k]) => state.consent[k]);
  return page({
    top: registerTop(2),
    body: `
      ${regProgress(2)}
      <div class="card emerald" style="padding:18px">
        <div class="row" style="gap:11px">
          <div style="width:42px;height:42px;border-radius:12px;background:rgba(255,255,255,.12);display:grid;place-items:center">${ic('shield-check', 21)}</div>
          <div class="grow"><div class="strong" style="font-size:14px">Persetujuan eksplisit</div><div class="caption" style="color:rgba(255,255,255,.74)">Tidak ada yang dicentang otomatis.</div></div>
        </div>
      </div>

      <div class="card mt-12">
        <div class="row between"><div class="h3">Yang perlu diketahui</div>${chip('Ringkas', 'info', 'info')}</div>
        <div class="rule mt-12"><div class="ic">${ic('lock', 16)}</div><div><div class="t">Enkripsi &amp; akses terbatas</div><div class="d">Relawan hanya melihat lansia di klasternya. Keluarga hanya lansia yang terhubung.</div></div></div>
        <div class="rule mt-12"><div class="ic">${ic('activity', 16)}</div><div><div class="t">Tujuan sensor</div><div class="d">Mendeteksi indikasi di luar acuan, bukan mendiagnosis penyakit.</div></div></div>
        <div class="rule mt-12"><div class="ic">${ic('image', 16)}</div><div><div class="t">Foto kunjungan</div><div class="d">Hanya dari kamera langsung. Otomatis dihapus setelah 7 hari.</div></div></div>
        <div class="rule mt-12"><div class="ic">${ic('heart-pulse', 16)}</div><div><div class="t">Bukan diagnosis medis</div><div class="d">Setiap indikasi tetap perlu pengecekan fisik atau tenaga medis.</div></div></div>
      </div>

      <div class="card mt-12">
        <div class="h3 mb-4">Persetujuan</div>
        <div class="caption mb-8">Centang satu per satu untuk melanjutkan.</div>
        ${keys.map(([k, t, d]) => `<button class="checkline ${state.consent[k] ? 'checked' : ''}" data-act="toggle-consent" data-key="${k}" aria-pressed="${!!state.consent[k]}">
          <span class="check ${state.consent[k] ? 'on' : ''}">${ic('check', 13)}</span>
          <span class="grow"><span class="t">${t}</span><span class="d">${d}</span></span>
        </button>`).join('')}
        <div class="field-hint mt-8">${ic('info')} Persetujuan dapat dicabut kapan saja dari Pengaturan.</div>
      </div>

      <div class="alert warn mt-12">${ic('alert-triangle')}<div><span class="t">Jika tidak setuju,</span> pendaftaran tidak dapat dilanjutkan. Diskusikan dengan keluarga lansia terlebih dahulu.</div></div>
    `,
    dock: `
      <button class="btn btn-primary ${all ? '' : 'disabled'}" ${all ? 'data-act="go" data-target="rt-register-3"' : 'disabled aria-disabled="true"'}>Setujui &amp; lanjut ${ic('arrow-right')}</button>
      ${all ? '' : '<div class="caption center mt-8">Centang keempat pernyataan untuk melanjutkan</div>'}
    `,
  });
}
reg('rt-register-2', rtRegister2);

function qrArt() {
  const cells = [];
  const n = 21;
  const seed = [3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5, 8, 9, 7, 9, 3, 2, 3, 8, 4, 6];
  for (let y = 0; y < n; y++) {
    for (let x = 0; x < n; x++) {
      const corner = (x < 7 && y < 7) || (x > 13 && y < 7) || (x < 7 && y > 13);
      if (corner) continue;
      if ((x * 7 + y * 11 + seed[(x + y) % seed.length]) % 5 < 2) cells.push(`<rect x="${x}" y="${y}" width="1" height="1" />`);
    }
  }
  const finder = (x, y) => `<g transform="translate(${x} ${y})"><rect width="7" height="7" fill="none" stroke="currentColor" stroke-width="1"/><rect x="2" y="2" width="3" height="3" fill="currentColor"/></g>`;
  return `<svg viewBox="0 0 21 21" width="132" height="132" style="color:#0f172a" aria-label="Contoh QR perangkat">
    <rect width="21" height="21" fill="#fff"/>${cells.join('')}${finder(0, 0)}${finder(14, 0)}${finder(0, 14)}
  </svg>`;
}

function rtRegister3() {
  state.paired = state.paired !== false;
  return page({
    top: registerTop(3),
    body: `
      ${regProgress(3)}
      <div class="card center" style="padding:20px">
        <div style="position:relative;width:172px;height:172px;margin:0 auto;border-radius:18px;background:#f8fafc;border:1px solid var(--border);display:grid;place-items:center">
          ${qrArt()}
          <span style="position:absolute;top:10px;left:10px;width:18px;height:18px;border-top:2px solid var(--emerald);border-left:2px solid var(--emerald);border-radius:5px 0 0 0"></span>
          <span style="position:absolute;top:10px;right:10px;width:18px;height:18px;border-top:2px solid var(--emerald);border-right:2px solid var(--emerald);border-radius:0 5px 0 0"></span>
          <span style="position:absolute;bottom:10px;left:10px;width:18px;height:18px;border-bottom:2px solid var(--emerald);border-left:2px solid var(--emerald);border-radius:0 0 0 5px"></span>
          <span style="position:absolute;bottom:10px;right:10px;width:18px;height:18px;border-bottom:2px solid var(--emerald);border-right:2px solid var(--emerald);border-radius:0 0 5px 0"></span>
        </div>
        <div class="h3 mt-12">Pindai QR pada gelang</div>
        <div class="caption mt-4">Arahkan kamera ke QR di bagian dalam gelang. Satu gelang hanya untuk satu lansia.</div>
        <button class="btn btn-outline btn-sm mt-12" data-act="pair-scan" style="margin:0 auto">${ic('scan', 15)} Buka kamera pemindai</button>
      </div>

      <div class="row mt-16" style="gap:10px"><div class="hr grow" style="margin:0"></div><span class="caption">atau kode manual</span><div class="hr grow" style="margin:0"></div></div>

      <div class="card mt-12">
        <div class="field" style="margin-bottom:12px">
          <label class="label">Kode perangkat</label>
          <div class="input-wrap">${ic('band')}<input value="BAND-011" style="font-family:var(--font-mono);letter-spacing:.08em" /><button class="btn btn-xs btn-primary" data-act="pair-connect">Hubungkan</button></div>
        </div>
        ${state.paired ? `
          <div class="banner ok">${ic('check-circle')} BAND-011 terhubung · baterai 92%</div>
          <div class="row mt-8" style="gap:6px"><span class="caption">Firmware v1.4.2</span><span class="caption">·</span><span class="caption">Sinyal kuat</span><span class="caption">·</span><span class="caption">Tersinkron 09.41</span></div>
        ` : `<div class="banner warn">${ic('clock')} Belum ada perangkat terhubung.</div>`}
      </div>

      <div class="card mt-12">
        <div class="row between">
          <div style="max-width:250px"><div class="h3">Mode kontingensi</div><div class="caption mt-4">Jika gelang belum tersedia. Penjagaan sensor tidak aktif.</div></div>
          <button class="switch ${state.contingency ? 'on' : ''}" data-act="toggle-contingency" aria-label="Aktifkan mode kontingensi" aria-pressed="${!!state.contingency}"></button>
        </div>
        ${state.contingency ? `<div class="alert danger mt-12">${ic('alert-triangle')}<div><span class="t">Sensor belum aktif.</span> Hanya kunjungan relawan yang berjalan. Alarm otomatis tidak akan dikirim sampai gelang dipasangkan.</div></div>` : ''}
      </div>

      <div class="alert info mt-12">${ic('info')}<div>Gelang tidak memiliki layar atau tombol. Lansia tidak perlu mengoperasikan apa pun.</div></div>
    `,
    dock: `<button class="btn btn-primary" data-act="go" data-target="rt-register-4">Lanjut ke koneksi WiFi ${ic('arrow-right')}</button>`,
  });
}
reg('rt-register-3', rtRegister3);

function rtRegister4() {
  return page({
    top: registerTop(4),
    body: `
      ${regProgress(4)}
      <div class="card">
        <div class="row between">
          <div class="row">${avatar('Ibu Nur', 'amber')}<div><div class="strong" style="font-size:13.5px">Ibu Nur · C12</div><div class="caption">BAND-011</div></div></div>
          ${chip('BLE terhubung', 'ok', 'bluetooth')}
        </div>
        <div class="divider"></div>
        <div class="row between"><span class="caption">Gelang</span><span class="small strong">Terpasang &amp; aktif</span></div>
        <div class="row between mt-8"><span class="caption">Baterai</span><span class="small strong row" style="gap:4px">${ic('battery', 14)} 92%</span></div>
      </div>

      <div class="card mt-12">
        <div class="h3 mb-12">WiFi rumah</div>
        <div class="field">
          <label class="label">Nama jaringan <span class="opt">2,4 GHz</span></label>
          <div class="input-wrap">${ic('wifi')}<input value="RumahNur_2G" /><span class="suffix">2.4G</span></div>
        </div>
        <div class="field">
          <label class="label">Password</label>
          <div class="input-wrap">${ic('lock')}<input type="password" value="nur12345" /><button class="iconbtn" style="width:28px;height:28px;margin-right:-6px" data-act="toast" data-msg="Password ditampilkan sementara">${ic('eye', 16)}</button></div>
          <div class="field-hint">${ic('info')} Kredensial dikirim terenkripsi ke gelang dan tidak disimpan di server.</div>
        </div>
        <div class="row between mt-8">
          <span class="caption">Kekuatan sinyal</span>
          <span class="row" style="gap:2px;align-items:flex-end">
            ${[8, 12, 16, 20].map((h, i) => `<i style="display:block;width:4px;height:${h}px;border-radius:2px;background:${i < 3 ? 'var(--emerald)' : '#e2e8f0'}"></i>`).join('')}
            <span class="caption" style="margin-left:4px">Baik</span>
          </span>
        </div>
        <div class="banner ok mt-12">${ic('send')} Kredensial terkirim · waktu gelang tersinkron 09.41</div>
      </div>

      <div class="card mt-12">
        <div class="h3 mb-8">Pemeriksaan akhir</div>
        <div class="row between" style="padding:7px 0"><span class="small">Profil &amp; persetujuan</span>${chip('Lengkap', 'ok', 'check')}</div>
        <div class="row between" style="padding:7px 0;border-top:1px solid #f1f5f9"><span class="small">Pairing gelang</span>${chip('BAND-011', 'ok', 'check')}</div>
        <div class="row between" style="padding:7px 0;border-top:1px solid #f1f5f9"><span class="small">Koneksi WiFi</span>${chip('Terhubung', 'ok', 'wifi')}</div>
        <div class="row between" style="padding:7px 0;border-top:1px solid #f1f5f9"><span class="small">Relawan penanggung jawab</span><span class="small strong">Mas Andi</span></div>
        <div class="row between" style="padding:7px 0;border-top:1px solid #f1f5f9"><span class="small">Jadwal kunjungan</span><span class="small strong">07.00 · 15.30</span></div>
      </div>

      <div class="alert warn mt-12">${ic('alert-triangle')}<div><span class="t">Pastikan gelang dipakai.</span> Jika gelang dilepas lebih dari 15 menit, buzzer akan berbunyi saat tidak diisi daya.</div></div>
    `,
    dock: `<button class="btn btn-emerald" data-act="activate-care">${ic('shield-check')} Aktifkan Penjagaan 24/7</button>`,
  });
}
reg('rt-register-4', rtRegister4);

function rtRegisterSuccess() {
  return page({
    top: topbar({ title: 'Aktivasi', sub: 'Ibu Nur Aini · C12', back: false, right: `<button class="iconbtn" data-act="go" data-target="rt-home" aria-label="Tutup">${ic('x')}</button>` }),
    body: `
      <div class="success-hero">
        <div class="success-seal">${ic('check', 30)}</div>
        <div class="eyebrow" style="color:#6ee7b7">Penjagaan aktif</div>
        <div class="display mt-4" style="font-size:30px">Ibu Nur Aini<br>terpantau 24/7</div>
        <p class="small mt-8" style="color:#a7b4c8;line-height:1.55">Gelang aktif, jadwal kunjungan berjalan, dan keluarga sudah diundang.</p>
        <div class="row mt-16" style="gap:6px">${chip('BAND-011', 'ok', 'band')}${chip('WiFi terhubung', 'info', 'wifi')}${chip('Relawan aktif', 'ok', 'user-check')}</div>
      </div>

      <div class="card mt-12">
        <div class="row between"><div class="h3">Identitas &amp; penanggung jawab</div>${chip('Terverifikasi', 'ok', 'badge-check')}</div>
        <div class="row mt-12">${avatar('Ibu Nur', 'amber', 'lg')}<div class="grow"><div class="elder-name">Ibu Nur Aini</div><div class="elder-meta">70 th · Rumah C12 · Blok C</div><div class="caption mt-4">Klaster C-2</div></div></div>
        <div class="divider"></div>
        ${kv('Relawan penanggung jawab', 'Mas Andi Pratama')}
        ${kv('Nomor relawan', '0812-3456-7802')}
        ${kv('Ketua RT', 'Pak Hendra')}
      </div>

      <div class="card mt-12">
        <div class="row between"><div class="h3">Perangkat &amp; koneksi</div>${chip('Online', 'ok', 'wifi')}</div>
        <div class="grid-3 mt-12">
          <div class="metric"><div class="m-top">${ic('battery')} Baterai</div><div class="m-val"><b>92</b><span>%</span></div><div class="m-sub">± 4 hari</div></div>
          <div class="metric"><div class="m-top">${ic('wifi')} WiFi</div><div class="m-val"><b>3</b><span>/4</span></div><div class="m-sub">Sinyal baik</div></div>
          <div class="metric"><div class="m-top">${ic('clock')} Sinkron</div><div class="m-val"><b>09</b><span>.41</span></div><div class="m-sub">Waktu gelang</div></div>
        </div>
      </div>

      <div class="card mt-12">
        <div class="row between"><div class="h3">Jadwal kunjungan</div>${chip('Aktif', 'ok', 'check')}</div>
        <div class="row between mt-12"><div><div class="small strong">Pagi</div><div class="caption">Senin–Minggu</div></div><span class="mono strong" style="font-size:13px">07.00–10.00</span></div>
        <div class="row between mt-8"><div><div class="small strong">Sore</div><div class="caption">Senin–Minggu</div></div><span class="mono strong" style="font-size:13px">15.30–17.30</span></div>
      </div>

      <div class="card mt-12">
        <div class="row between"><div class="h3">Undangan keluarga</div>${chip('Terkirim', 'info', 'send')}</div>
        <div class="caption mt-4">Dian (anak) · +62 812-3456-7805</div>
        <div class="banner info mt-8">${ic('clock')} Menunggu Dian bergabung. Kode berlaku 7 hari.</div>
        <button class="btn btn-sm btn-outline mt-12" data-act="toast" data-msg="Undangan keluarga dikirim ulang">${ic('refresh', 14)} Kirim ulang undangan</button>
      </div>

      <div class="card mt-12">
        <div class="row between"><div class="h3">Ringkasan sensor</div><span class="caption">Pembacaan pertama</span></div>
        <div class="grid-3 mt-12">
          <div class="metric"><div class="m-top">${ic('heart')} Denyut</div><div class="m-val"><b>75</b><span>bpm</span></div><div class="m-sub">Dalam acuan</div></div>
          <div class="metric"><div class="m-top">${ic('droplet')} SpO₂</div><div class="m-val"><b>97</b><span>%</span></div><div class="m-sub">Dalam acuan</div></div>
          <div class="metric"><div class="m-top">${ic('thermometer')} Suhu</div><div class="m-val"><b>34,3</b><span>°C</span></div><div class="m-sub">Kulit pergelangan</div></div>
        </div>
        <div class="caption mt-8">Data contoh. Angka bukan jaminan kondisi medis.</div>
      </div>

      <div class="alert neutral mt-16">${ic('info')}<div>Pemantauan dimulai. Nilai sensor pertama biasanya tiba dalam 1–2 menit.</div></div>
    `,
    dock: `<button class="btn btn-primary" data-act="reset" data-target="rt-home">Kembali ke Beranda RT ${ic('arrow-right')}</button>`,
  });
}
reg('rt-register-success', rtRegisterSuccess);

/* ------------------------------------------------------------------ Calendar sheet */
function openCalendarSheet() {
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  // November 2026 starts on Sunday (index 6 for Monday-first grid)
  const offset = 6;
  const total = 30;
  const marks = { 3: 'ok', 7: 'danger', 12: 'ok', 18: 'ok', 23: 'danger', 28: 'ok', 29: 'today' };
  let cells = '';
  for (let i = 0; i < offset; i++) cells += '<div></div>';
  for (let d = 1; d <= total; d++) {
    const future = d > 29;
    const m = marks[d];
    cells += `<button ${future ? 'disabled' : ''} data-act="cal-pick" data-day="${d}" style="
      aspect-ratio:1;border:0;background:${d === 29 ? 'var(--navy)' : 'transparent'};color:${future ? '#cbd5e1' : d === 29 ? '#fff' : 'var(--navy)'};
      border-radius:10px;font-family:var(--font-display);font-weight:700;font-size:12.5px;position:relative;display:grid;place-items:center">
      ${d}
      ${m && m !== 'today' ? `<span style="position:absolute;bottom:5px;width:5px;height:5px;border-radius:50%;background:${m === 'danger' ? '#ef4444' : '#22c55e'}"></span>` : ''}
      ${d === 29 ? '<span style="position:absolute;bottom:4px;width:4px;height:4px;border-radius:50%;background:#34d399"></span>' : ''}
    </button>`;
  }
  openSheet(`
    <div class="sheet-handle"></div>
    <div class="row between mb-12">
      <button class="iconbtn" data-act="cal-nav" aria-label="Bulan sebelumnya">${ic('chevron-left')}</button>
      <div class="h3">November 2026</div>
      <button class="iconbtn" data-act="cal-nav" aria-label="Bulan berikutnya">${ic('chevron-right')}</button>
    </div>
    <div style="display:grid;grid-template-columns:repeat(7,1fr);gap:3px;text-align:center" class="caption">
      ${days.map((d) => `<div style="padding:4px 0;font-weight:700;color:var(--slate-400)">${d}</div>`).join('')}
      ${cells}
    </div>
    <div class="legend mt-12">
      <span><i class="dot ok"></i>Kunjungan</span>
      <span><i class="dot danger"></i>Darurat</span>
      <span><i class="dot" style="background:var(--navy)"></i>Hari ini</span>
    </div>
    <div class="banner slate mt-12">${ic('info')} Tanggal mendatang nonaktif. Arsip &gt; 30 hari lewat ekspor.</div>
    <button class="btn btn-primary mt-12" data-act="cal-apply">Tampilkan tanggal terpilih</button>
  `);
}

/* ------------------------------------------------------------------ Actions */
Object.assign(Actions, {
  'calendar-sheet': openCalendarSheet,
  'cal-nav': () => toast('Bulan lain belum tersedia di prototipe', 'info'),
  'cal-pick': (d) => { state.calendarDay = Number(d.day); toast('Tanggal dipilih: ' + d.day + ' Nov', 'info'); },
  'cal-apply': () => { closeOverlay(); toast('Menampilkan riwayat tanggal terpilih'); },
  refresh: () => { toast('Data diperbarui 09.41'); },
  'call-family': () => openContactSheet('Rina', '0812-9876-5432', 'Anak kandung Pak Budi'),
  'redirect-case': () => {
    confirmDialog({
      icon: 'route', tone: 'warn', title: 'Alihkan ke relawan cadangan?',
      desc: 'Mas Andi Pratama akan menerima tugas ini. Bu Sari tetap melihat status dan keluarga diberi tahu tentang pengalihan.',
      confirm: 'Ya, alihkan', action: 'redirect-confirm',
    });
  },
  'redirect-confirm': () => { closeOverlay(); toast('Tugas dialihkan ke Mas Andi'); },
  logout: () => {
    confirmDialog({
      icon: 'log-out', tone: 'danger', title: 'Keluar dari akun?',
      desc: 'Anda perlu masuk kembali dengan nomor WhatsApp dan kode lingkungan untuk memantau wilayah.',
      confirm: 'Ya, keluar', action: 'logout-confirm', danger: true,
    });
  },
  'logout-confirm': () => { closeOverlay(); resetTo('splash'); },
  'reg-condition': (d) => {
    const c = d.cond;
    const arr = state.regConditions || [];
    state.regConditions = arr.includes(c) ? arr.filter((x) => x !== c) : [...arr, c];
    paint();
  },
  'reg-back': () => back(),
  'close-register': () => {
    confirmDialog({
      icon: 'alert-triangle', tone: 'warn', title: 'Batalkan pendaftaran?',
      desc: 'Data yang sudah diisi belum disimpan dan akan hilang.',
      confirm: 'Ya, batalkan', action: 'cancel-register', danger: true,
    });
  },
  'cancel-register': () => { closeOverlay(); resetTo('rt-home'); },
  'pair-scan': () => { toast('Membuka kamera pemindai QR', 'info'); },
  'pair-connect': () => { state.paired = true; paint(); toast('BAND-011 terhubung'); },
  'toggle-contingency': () => { state.contingency = !state.contingency; paint(); },
  'activate-care': () => {
    toast('Mengaktifkan penjagaan 24/7…', 'info');
    setTimeout(() => resetTo('rt-register-success'), 700);
  },
  reset: (d) => { resetTo(d.target); },
});
