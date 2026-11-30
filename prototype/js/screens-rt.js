/* ==========================================================================
   Ketua RT / Kader — Beranda, Wilayah, Tim relawan, Blok & jadwal
   ========================================================================== */

const RT_HEADER = (title = 'Pantauan wilayah', sub = 'Minggu, 29 Nov · Piket pagi Bu Sari') => `
  <header class="appbar" style="padding:14px 20px 8px; min-height:66px">
    <div class="grow">
      <div class="eyebrow" style="font-size:9.5px">RT 04 / RW 02 · Srodol Wetan</div>
      <div class="appbar-title" style="font-size:23px; margin-top:3px">${esc(title)}</div>
      <div class="appbar-sub" style="margin-top:3px">${esc(sub)}</div>
    </div>
    <div class="appbar-actions">
      <button class="iconbtn bordered" data-act="go" data-target="rt-register-1" aria-label="Tambah lansia" style="margin-right:2px">${ic('plus')}</button>
      ${bellBtn(4)}
    </div>
  </header>`;

function rtElderCard(e, actions) {
  const tone = e.status === 'danger' ? 'danger' : e.status === 'warn' ? 'warn' : e.status === 'ok' ? 'ok' : '';
  const statusTone = e.status === 'danger' ? 'danger' : e.status === 'warn' ? 'warn' : e.status === 'ok' ? 'ok' : 'info';
  const statusIcon = e.status === 'danger' ? 'alert-triangle' : e.status === 'warn' ? 'clock' : e.status === 'ok' ? 'check-circle' : 'map-pin';
  return `<div class="elder-card ${tone}">
    <div class="lead-strip"></div>
    <div class="elder-body">
      <div class="row top">
        ${avatar(e.name, e.status === 'danger' ? 'rose' : e.status === 'warn' ? 'amber' : e.status === 'ok' ? 'emerald' : 'slate')}
        <div class="grow" style="min-width:0">
          <div class="row between" style="gap:6px">
            <div class="elder-name">${esc(e.name)}</div>
            ${chip(e.statusText, statusTone, statusIcon)}
          </div>
          <div class="elder-meta">${e.age} th · Rumah ${esc(e.house)} · ${esc(e.device)}</div>
        </div>
      </div>
      <div class="elder-desc">${esc(e.note)}</div>
      <div class="row between mt-8">
        <span class="caption row" style="gap:4px">${ic('clock', 12)} ${esc(e.time)}</span>
        <span class="caption">${esc(e.cluster)}</span>
      </div>
      ${actions ? `<div class="elder-actions">${actions}</div>` : ''}
    </div>
  </div>`;
}

function rtHome() {
  const byStatus = (s) => DB.elders.filter((e) => e.status === s);
  const pending = DB.elders.filter((e) => e.status === 'warn');
  const ok = DB.elders.filter((e) => e.status === 'ok' || e.status === 'info');
  const alerts = DB.elders.filter((e) => e.status === 'danger');

  return page({
    top: RT_HEADER(),
    body: `
      <div class="card" style="padding:15px">
        <div class="row between mb-12">
          <div class="strong" style="font-size:13px">Ringkasan hari ini</div>
          <span class="caption row" style="gap:4px">${ic('refresh', 12)} Diperbarui 09.41</span>
        </div>
        <div class="kpi-row">
          <div class="kpi"><div class="n">12<small>lansia</small></div><div class="l">Total</div></div>
          <div class="kpi ok"><div class="n">8</div><div class="l">${ic('check', 10)} Aman/izin</div></div>
          <div class="kpi"><div class="n" style="color:#b45309">3</div><div class="l">${ic('clock', 10)} Belum dicek</div></div>
          <div class="kpi danger"><div class="n">1</div><div class="l">${ic('alert-triangle', 10)} Darurat</div></div>
        </div>
        <div class="meter mt-16" role="img" aria-label="Komposisi wilayah: 8 aman atau izin, 3 belum dicek, 1 darurat">
          <i style="width:58.3%;background:var(--success)"></i>
          <i style="width:8.3%;background:#38bdf8"></i>
          <i style="width:25%;background:var(--warning)"></i>
          <i style="width:8.3%;background:var(--danger)"></i>
        </div>
        <div class="legend">
          <span><i class="dot ok"></i>Aman / izin 8</span>
          <span><i class="dot" style="background:#38bdf8"></i>Izin 1</span>
          <span><i class="dot warn"></i>Belum dicek 3</span>
          <span><i class="dot danger"></i>Darurat 1</span>
        </div>
      </div>

      <div class="alert danger mt-12" style="align-items:flex-start">
        ${ic('alert-triangle')}
        <div class="grow">
          <div class="t">1 darurat sedang ditangani</div>
          <div style="margin-top:1px">Pak Budi B14 · kemungkinan jatuh · Bu Sari menuju lokasi.</div>
        </div>
        <button class="iconbtn" style="width:32px;height:32px;color:#b91c1c" data-act="go" data-target="rt-followup" aria-label="Buka tindak lanjut">${ic('chevron-right', 18)}</button>
      </div>

      ${sectionHead('Perlu tindakan', 'Tindak lanjut', 'rt-followup')}
      ${alerts.map((e) => rtElderCard(e, `
        <button class="btn btn-sm btn-danger" data-act="go" data-target="rt-followup">${ic('eye', 14)} Lihat penanganan</button>
        <button class="btn btn-sm btn-outline" data-act="call-volunteer">${ic('phone', 14)} Hubungi relawan</button>
      `)).join('')}
      ${pending.slice(0, 1).map((e) => rtElderCard(e, `
        <button class="btn btn-sm btn-outline" data-act="remind-volunteer">${ic('bell-ring', 14)} Ingatkan relawan</button>
        <button class="btn btn-sm btn-soft" data-act="go" data-target="rt-followup">${ic('route', 14)} Alihkan</button>
      `)).join('')}
      <div class="row mt-8" style="gap:6px">
        <span class="dot warn"></span>
        <span class="caption">${pending.length} lansia lain belum check-in pagi ini.</span>
        <button class="link" style="margin-left:auto;font-size:11.5px" data-act="go" data-target="rt-followup">Lihat</button>
      </div>

      ${sectionHead('Semua lansia', 'Kelola', 'rt-area')}
      ${DB.elders.filter((e) => e.key !== 'budi' && e.key !== 'darmo').slice(0, 4).map((e) => rtElderCard(e, '')).join('')}
      <div class="list mt-8">
        <button class="list-item" data-act="go" data-target="rt-area">
          <span class="grow small strong">Lihat 6 lansia lainnya</span>
          <span class="caption">Aman &amp; terjadwal</span>
          <span class="chev">${ic('chevron-right')}</span>
        </button>
      </div>

      <div class="alert neutral mt-16">${ic('info')}<div>Status “aman” berarti tidak ada indikasi di luar acuan dan kunjungan berjalan. Ini bukan diagnosis medis.</div></div>
    `,
    nav: 'rt', active: 'rt-home',
  });
}
reg('rt-home', rtHome);

/* ------------------------------------------------------------------ Wilayah */
function rtArea() {
  return page({
    top: topbar({ title: 'Wilayah', sub: 'RT 04 / RW 02 · 12 rumah', right: `<button class="iconbtn bordered" data-act="go" data-target="rt-team" aria-label="Tim relawan">${ic('users')}</button>` }),
    body: `
      <div class="card navy">
        <div class="row between">
          <div>
            <div class="eyebrow" style="color:#94a3b8">Cakupan relawan</div>
            <div class="h2 mt-4">4 mikro-klaster</div>
          </div>
          <div class="avatar-stack">
            ${['Bu Sari', 'Mas Andi', 'Pak Bambang'].map((n, i) => `<div class="avatar sm ${i === 0 ? 'emerald' : i === 1 ? 'slate' : 'amber'}">${initials(n)}</div>`).join('')}
          </div>
        </div>
        <div class="row mt-16" style="gap:20px">
          <div><div class="display" style="font-size:24px">6</div><div class="caption" style="color:#94a3b8">Rumah / blok</div></div>
          <div><div class="display" style="font-size:24px">2–3</div><div class="caption" style="color:#94a3b8">Rumah per klaster</div></div>
          <div><div class="display" style="font-size:24px;color:#6ee7b7">2</div><div class="caption" style="color:#94a3b8">Relawan aktif</div></div>
        </div>
      </div>

      <div class="alert warn mt-12">${ic('clock')}<div><span class="t">Klaster C-2 menunggu relawan.</span> Pak Bambang belum terverifikasi — sementara ditangani Mas Andi sebagai cadangan.</div></div>

      ${DB.clinics.map((block) => `
        <div class="card mt-12">
          <div class="row between">
            <div>
              <div class="h3">${esc(block.block)}</div>
              <div class="caption mt-4">${block.houses.length} rumah · ${block.clusters.length} klaster</div>
            </div>
            <div class="row" style="gap:4px">
              ${block.houses.map((h) => {
                const e = DB.elders.find((x) => x.house === h);
                return `<span class="house-chip ${e && e.status === 'danger' ? 'alert' : ''}">${h}</span>`;
              }).join('')}
            </div>
          </div>
          <div class="divider"></div>
          ${block.clusters.map((c, i) => `
            <div class="rule" style="padding:11px 0;${i ? 'border-top:1px solid #f1f5f9' : ''}">
              <div class="ic" style="background:${c.primary === 'Pak Bambang' ? '#fffbeb' : '#ecfdf5'};color:${c.primary === 'Pak Bambang' ? '#b45309' : '#047857'}">${ic('home', 16)}</div>
              <div class="grow">
                <div class="row between"><div class="t">${esc(c.name)}</div><span class="tiny muted">${esc(c.houses)}</span></div>
                <div class="d">${esc(c.primary)} <span style="color:#cbd5e1">·</span> cadangan ${esc(c.backup)}</div>
              </div>
              ${c.primary === 'Pak Bambang' ? chip('Menunggu', 'warn', 'clock') : chip('Aktif', 'ok', 'check')}
            </div>`).join('')}
        </div>`).join('')}

      <div class="grid-2 mt-12">
        <button class="card" style="text-align:left;padding:14px" data-act="go" data-target="rt-team">
          ${ic('users', 20)}<div class="strong mt-8" style="font-size:12.5px">Tim relawan</div><div class="caption">Kelola akses</div>
        </button>
        <button class="card" style="text-align:left;padding:14px" data-act="go" data-target="rt-blocks">
          ${ic('route', 20)}<div class="strong mt-8" style="font-size:12.5px">Blok &amp; jadwal</div><div class="caption">Atur piket</div>
        </button>
      </div>

      <div class="alert neutral mt-16">${ic('shield')}<div><span class="t">Relawan hanya melihat rumah di klasternya.</span> Data lansia di luar penugasan tidak dapat diakses.</div></div>
    `,
    nav: 'rt', active: 'rt-area',
  });
}
reg('rt-area', rtArea);

/* ------------------------------------------------------------------ Tim relawan */
function rtTeam() {
  return page({
    top: topbar({ title: 'Tim relawan', sub: '2 aktif · 1 menunggu', right: `<button class="iconbtn bordered" data-act="go" data-target="rt-team-add" aria-label="Tambah relawan">${ic('user-plus')}</button>` }),
    body: `
      <div class="card tight">
        <div class="row">
          ${ic('shield-check', 18)}<div class="grow small"><b>Relawan hanya melihat rumah yang ditugaskan.</b> Bukti foto dan data sensor dibatasi sesuai klaster.</div>
        </div>
      </div>

      ${DB.volunteers.map((v) => `
        <div class="card mt-12">
          <div class="row top">
            ${avatar(v.name, v.tone, 'lg')}
            <div class="grow">
              <div class="row between"><div class="elder-name">${esc(v.name)}</div>${chip(v.status, v.chip, v.chip === 'ok' ? 'check-circle' : 'clock')}</div>
              <div class="elder-meta">${esc(v.block)} · ${esc(v.role)}</div>
              <div class="caption mt-4 mono">${esc(v.phone)}</div>
            </div>
          </div>
          <div class="divider" style="margin:12px 0"></div>
          <div class="row" style="gap:6px">
            <button class="btn btn-sm btn-soft" data-act="wa-contact" data-name="${esc(v.name)}">${ic('message', 14)} WhatsApp</button>
            ${v.chip === 'warn'
              ? `<button class="btn btn-sm btn-outline" data-act="toast" data-msg="Undangan verifikasi dikirim ulang">${ic('refresh', 14)} Kirim ulang</button>`
              : `<button class="btn btn-sm btn-outline" data-act="go" data-target="vol-shift">${ic('calendar', 14)} Jadwal</button>`}
            <button class="iconbtn" style="width:38px;height:38px;margin-left:auto" data-act="volunteer-actions" data-name="${esc(v.name)}" aria-label="Aksi relawan">${ic('more', 18)}</button>
          </div>
        </div>`).join('')}

      <button class="btn btn-outline mt-12" data-act="go" data-target="rt-team-add">${ic('user-plus')} Tambah relawan</button>

      <div class="alert info mt-16">${ic('info')}<div><span class="t">Pengalihan otomatis.</span> Jika relawan utama tidak merespons dalam 3 menit, tugas diteruskan ke relawan cadangan.</div></div>
    `,
    nav: 'rt', active: 'rt-area',
  });
}
reg('rt-team', rtTeam);

function rtTeamAdd() {
  return page({
    top: topbar({ title: 'Tambah relawan', sub: 'Undang melalui WhatsApp', right: `<span class="chip chip-outline">Langkah 1/1</span>` }),
    body: `
      <div class="card">
        <div class="field">
          <label class="label">Nama lengkap</label>
          <div class="input-wrap">${ic('user')}<input placeholder="Nama sesuai KTP" value="Pak Joko Susilo" /></div>
        </div>
        <div class="field">
          <label class="label">Nomor WhatsApp</label>
          <div class="input-wrap">${ic('phone')}<input value="0812-3456-7804" /><button class="btn btn-xs btn-soft emerald" data-act="send-otp" style="margin-right:-5px">Kirim OTP</button></div>
          <div class="field-hint">${ic('info')} Nomor ini akan menerima undangan dan OTP verifikasi.</div>
        </div>
        ${state.otpSent ? `
          <div class="banner ok mb-12">${ic('check-circle')} OTP terkirim ke WhatsApp · berlaku 5 menit</div>
          <div class="field">
            <label class="label">Kode OTP <span class="opt">6 digit</span></label>
            <div class="input-wrap">${ic('lock')}<input inputmode="numeric" maxlength="6" placeholder="••••••" value="284915" style="letter-spacing:.35em;font-family:var(--font-mono)" /></div>
            <div class="field-hint">${ic('clock')} Kode salah atau kedaluwarsa? ${''}<button class="link" style="font-size:11.5px;padding:0" data-act="send-otp">Kirim ulang</button></div>
          </div>
        ` : `<div class="banner info mb-12">${ic('info')} Kirim OTP untuk memverifikasi nomor relawan.</div>`}

        <div class="field">
          <label class="label">Blok penugasan</label>
          <div class="input-wrap">${ic('map')}<select><option>Blok B — Klaster B-2</option><option>Blok C — Klaster C-1</option><option>Blok C — Klaster C-2</option></select>${ic('chevron-down', 16)}</div>
        </div>
        <div class="field">
          <label class="label">Peran relawan</label>
          <div class="grid-2">
            <button class="option selected" data-act="toast" data-msg="Peran: relawan utama" style="align-items:flex-start"><span class="radio on" style="margin-top:2px"></span><span class="grow"><span class="t">Utama</span><span class="d">Menerima alarm pertama</span></span></button>
            <button class="option" data-act="toast" data-msg="Peran: relawan cadangan" style="align-items:flex-start"><span class="radio" style="margin-top:2px"></span><span class="grow"><span class="t">Cadangan</span><span class="d">Menerima pengalihan</span></span></button>
          </div>
        </div>
        <div class="alert neutral">${ic('info')}<div>Relawan akan aktif setelah OTP terverifikasi dan Ketua RT menyimpan. Status awal: <b>terverifikasi</b>.</div></div>
      </div>

      <div class="alert warn mt-12">${ic('alert-triangle')}<div><span class="t">Periksa nomor dengan benar.</span> Nomor yang salah berarti relawan tidak menerima alarm darurat.</div></div>
    `,
    dock: `<button class="btn btn-primary" data-act="save-volunteer">Simpan &amp; Aktifkan Relawan ${ic('check')}</button>`,
  });
}
reg('rt-team-add', rtTeamAdd);

/* ------------------------------------------------------------------ Blok & jadwal */
function rtBlocks() {
  return page({
    top: topbar({ title: 'Blok & jadwal', sub: '12 rumah · 4 klaster', right: `<button class="iconbtn bordered" data-act="add-block" aria-label="Tambah blok">${ic('plus')}</button>` }),
    body: `
      ${DB.clinics.map((b) => `
        <div class="card">
          <div class="row between">
            <div><div class="h3">${esc(b.block)}</div><div class="caption mt-4">${b.houses.length} rumah</div></div>
            <button class="btn btn-xs btn-soft" data-act="edit-block" data-block="${esc(b.block)}">${ic('edit', 13)} Ubah</button>
          </div>
          <div class="row wrap mt-12" style="gap:5px">
            ${b.houses.map((h) => `<span class="house-chip">${h}</span>`).join('')}
            <button class="house-chip" style="background:#fff;border:1px dashed var(--border-strong);color:var(--slate)" data-act="add-house" data-block="${esc(b.block)}">+ Rumah</button>
          </div>
          <div class="divider"></div>
          ${b.clusters.map((c, i) => `<div class="row between" style="padding:5px 0;${i ? 'border-top:1px solid #f1f5f9;margin-top:4px;padding-top:9px' : ''}">
            <div><div class="small strong">${esc(c.name)}</div><div class="caption">${esc(c.houses)}</div></div>
            <div style="text-align:right"><div class="caption">Utama · ${esc(c.primary)}</div><div class="caption">Cadangan · ${esc(c.backup)}</div></div>
          </div>`).join('')}
        </div>`).join('')}

      <div class="card mt-16">
        <div class="row between"><div class="h3">Jadwal kunjungan</div>${chip('Berlaku harian', 'info', 'clock')}</div>
        <div class="caption mt-4">Jendela waktu untuk bukti kunjungan relawan.</div>
        <div class="grid-2 mt-12">
          <div class="field" style="margin:0">
            <label class="label">Pagi</label>
            <div class="input-wrap">${ic('sunrise')}<input value="07.00" style="font-family:var(--font-mono)" /></div>
          </div>
          <div class="field" style="margin:0">
            <label class="label">Batas pagi</label>
            <div class="input-wrap">${ic('clock')}<input value="10.00" style="font-family:var(--font-mono)" /></div>
          </div>
          <div class="field" style="margin:0">
            <label class="label">Sore</label>
            <div class="input-wrap">${ic('sun')}<input value="15.30" style="font-family:var(--font-mono)" /></div>
          </div>
          <div class="field" style="margin:0">
            <label class="label">Batas sore</label>
            <div class="input-wrap">${ic('clock')}<input value="17.30" style="font-family:var(--font-mono)" /></div>
          </div>
        </div>
        <div class="alert neutral mt-12">${ic('info')}<div>Lewat dari batas waktu, kunjungan ditandai terlambat dan masuk Tindak lanjut.</div></div>
      </div>

      <div class="alert info mt-12">${ic('route')}<div><span class="t">Klaim darurat 3 menit.</span> Jika tidak diklaim, tugas otomatis dialihkan ke relawan cadangan.</div></div>
    `,
    dock: `<button class="btn btn-primary" data-act="toast" data-msg="Jadwal & blok tersimpan">Simpan pengaturan ${ic('check')}</button>`,
    nav: 'rt', active: 'rt-area',
  });
}
reg('rt-blocks', rtBlocks);

/* ------------------------------------------------------------------ Actions */
Object.assign(Actions, {
  'call-volunteer': () => openContactSheet('Bu Sari Rahmawati', '0812-3456-7801', 'Relawan utama Blok B'),
  'remind-volunteer': () => {
    toast('Pengingat dikirim ke relawan');
  },
  'wa-contact': (d) => {
    toast('Membuka WhatsApp · ' + (d.name || 'relawan'), 'info');
  },
  'volunteer-actions': (d) => {
    openSheet(`
      <div class="sheet-handle"></div>
      <div class="h3 mb-4">${esc(d.name)}</div>
      <div class="caption mb-12">Kelola akses relawan</div>
      <div class="list">
        <button class="list-item" data-act="toast" data-msg="Membuka WhatsApp relawan">${ic('message', 18)}<span class="grow small strong">Hubungi via WhatsApp</span>${ic('chevron-right', 18)}</button>
        <button class="list-item" data-act="toast" data-msg="Jadwal piket dibuka">${ic('calendar', 18)}<span class="grow small strong">Lihat jadwal piket</span>${ic('chevron-right', 18)}</button>
        <button class="list-item" data-act="resend-verify">${ic('refresh', 18)}<span class="grow small strong">Kirim ulang verifikasi</span>${ic('chevron-right', 18)}</button>
      </div>
      <button class="btn btn-outline mt-12" data-act="close-overlay">Tutup</button>
    `);
  },
  'resend-verify': () => { closeOverlay(); toast('Verifikasi dikirim ulang ke WhatsApp'); },
  'send-otp': () => {
    state.otpSent = true;
    paint();
    toast('OTP dikirim ke WhatsApp');
  },
  'save-volunteer': () => {
    toast('Relawan disimpan & diaktifkan');
    setTimeout(() => { resetTo('rt-team'); }, 500);
  },
  'add-block': () => {
    openSheet(`
      <div class="sheet-handle"></div>
      <div class="h3">Tambah blok / gang</div>
      <div class="caption mt-4 mb-12">Blok baru akan masuk ke pembagian mikro-klaster.</div>
      <div class="field"><label class="label">Nama blok</label><div class="input-wrap">${ic('map')}<input placeholder="Contoh: Blok D" /></div></div>
      <div class="field"><label class="label">Jumlah rumah</label><div class="input-wrap">${ic('home')}<input inputmode="numeric" value="3" /></div></div>
      <button class="btn btn-primary" data-act="add-block-save">Tambah blok</button>
    `);
  },
  'add-block-save': () => { closeOverlay(); toast('Blok baru ditambahkan'); },
  'add-house': (d) => { toast('Tambah rumah di ' + d.block, 'info'); },
  'edit-block': (d) => {
    openSheet(`
      <div class="sheet-handle"></div>
      <div class="h3">Ubah ${esc(d.block)}</div>
      <div class="caption mt-4 mb-12">Perubahan berlaku untuk jadwal berikutnya.</div>
      <div class="field"><label class="label">Nama blok</label><div class="input-wrap">${ic('map')}<input value="${esc(d.block)}" /></div></div>
      <div class="field"><label class="label">Catatan akses</label><textarea class="plain" placeholder="Contoh: gang sempit, parkir di depan masjid">Gang masuk dari Jl. Melati, lewati pos ronda.</textarea></div>
      <button class="btn btn-primary" data-act="toast-back" data-msg="Blok diperbarui">Simpan perubahan</button>
    `);
  },
});

function openContactSheet(name, phone, role) {
  openSheet(`
    <div class="sheet-handle"></div>
    <div class="row mb-12">${avatar(name, 'emerald')}<div class="grow"><div class="h3">${esc(name)}</div><div class="caption">${esc(role)} · ${esc(phone)}</div></div></div>
    <div class="alert neutral mb-12">${ic('info')}<div>Panggilan keluar akan membuka aplikasi telepon. Untuk demo, tidak ada panggilan nyata.</div></div>
    <button class="btn btn-primary" data-act="toast-close" data-msg="Membuka telepon…">${ic('phone')} Telepon ${esc(name.split(' ')[0])}</button>
    <button class="btn btn-outline mt-8" data-act="toast-close" data-msg="Membuka WhatsApp…">${ic('message')} Kirim WhatsApp</button>
    <button class="btn btn-ghost" data-act="close-overlay">Tutup</button>
  `);
}
Actions['toast-close'] = (d) => { closeOverlay(); toast(d.msg || 'Dibuka', 'info'); };
