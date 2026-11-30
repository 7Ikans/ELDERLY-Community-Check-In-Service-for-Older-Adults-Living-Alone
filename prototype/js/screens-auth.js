/* ==========================================================================
   Auth — Splash, Login, Login states
   ========================================================================== */

function splashScreen() {
  return `<div class="splash">
    <div class="splash-top">
      <div class="splash-logo">${ic('heart-pulse', 38)}</div>
      <h1>Elderly</h1>
      <p class="tag">Penjagaan lansia berbasis komunitas RT, dengan smartband yang bekerja 24/7 tanpa perlu HP.</p>
      <div class="splash-benefits">
        <div class="benefit">
          <div class="ic">${ic('users')}</div>
          <div><div class="t">Mikro-klaster relawan RT</div><div class="d">2–3 rumah terdekat per relawan, dengan cadangan.</div></div>
        </div>
        <div class="benefit">
          <div class="ic">${ic('band')}</div>
          <div><div class="t">Smartband 24/7 tanpa HP lansia</div><div class="d">Pantau denyut, SpO₂, dan kemungkinan jatuh.</div></div>
        </div>
        <div class="benefit">
          <div class="ic">${ic('shield-check')}</div>
          <div><div class="t">Bukti kunjungan live camera</div><div class="d">Terenkripsi, hanya untuk pihak berwenang.</div></div>
        </div>
      </div>
    </div>
    <div class="splash-bottom">
      <button class="btn" data-act="go" data-target="login">Mulai Masuk Aplikasi ${ic('arrow-right')}</button>
      <div class="foot">${ic('lock')} Bukan alat diagnosis medis · Data dilindungi</div>
    </div>
  </div>`;
}
reg('splash', splashScreen, { dark: true });

/* ------------------------------------------------------------------ Login */
const ROLE_META = {
  rt: { label: 'Ketua RT/Kader', short: 'Ketua RT', cta: 'Masuk sebagai Ketua RT' },
  vol: { label: 'Relawan', short: 'Relawan', cta: 'Masuk sebagai Relawan' },
  fam: { label: 'Keluarga', short: 'Keluarga', cta: 'Masuk sebagai Keluarga' },
};

function loginScreen() {
  const role = state.loginRole;
  const rtFields = `
    <div class="field">
      <label class="label" for="wa">Nomor WhatsApp <span class="opt">Wajib</span></label>
      <div class="input-wrap">${ic('phone')}<input id="wa" type="tel" inputmode="tel" value="0812-3456-7890" autocomplete="tel" /></div>
    </div>
    <div class="field">
      <label class="label" for="code">Kode lingkungan RT</label>
      <div class="input-wrap">${ic('key')}<input id="code" value="SRD-RT04" style="letter-spacing:.04em" /></div>
      <div class="field-hint">${ic('info')} Kode diberikan saat pendaftaran wilayah bersama RW.</div>
    </div>
    <div class="banner ok mt-8">${ic('check-circle')} Kode aktif · RT 04 / RW 02 Srodol Wetan</div>
    <button class="link mt-8" data-act="area-unregistered">Lingkungan belum terdaftar? ${ic('arrow-up-right')}</button>`;

  const volFields = `
    <div class="field">
      <label class="label" for="wa">Nomor WhatsApp terdaftar</label>
      <div class="input-wrap">${ic('phone')}<input id="wa" type="tel" value="0812-3456-7801" /></div>
    </div>
    <div class="field">
      <label class="label" for="code">Kode lingkungan RT</label>
      <div class="input-wrap">${ic('key')}<input id="code" value="SRD-RT04" /></div>
    </div>
    <div class="banner ok">${ic('badge-check')} Terverifikasi · Bu Sari Rahmawati · Blok B</div>
    <div class="alert neutral mt-12">${ic('info')}<div><span class="t">Akses dari Ketua RT.</span> Anda bisa masuk setelah didaftarkan dan diverifikasi oleh Ketua RT wilayah.</div></div>
    <button class="link mt-8" data-act="go" data-target="login-states">Belum terverifikasi? Lihat status</button>`;

  const famFields = `
    <div class="field">
      <label class="label" for="wa">Nomor WhatsApp wali</label>
      <div class="input-wrap">${ic('phone')}<input id="wa" type="tel" value="0812-9876-5432" /></div>
    </div>
    <div class="field">
      <label class="label" for="code">Kode undangan keluarga</label>
      <div class="input-wrap">${ic('key')}<input id="code" value="BUDI-B14-RINA" style="letter-spacing:.04em" /></div>
      <div class="field-hint">${ic('info')} Kode dikirim Ketua RT saat pendaftaran lansia atau lewat undangan keluarga.</div>
    </div>
    <div class="banner ok">${ic('link')} Terhubung ke Pak Budi Santoso · Rumah B14</div>
    <div class="alert neutral mt-12">${ic('shield')}<div><span class="t">Akses terbatas pada 1 lansia.</span> Anda hanya dapat melihat data lansia yang terhubung dengan akun ini.</div></div>
    <button class="link mt-8" data-act="family-help">Di mana kode undangan saya? ${ic('help-circle')}</button>`;

  const content = role === 'rt' ? rtFields : role === 'vol' ? volFields : famFields;

  return page({
    top: topbar({ title: 'Masuk', sub: 'Pilih peran Anda', back: true, action: 'go', backTo: 'splash' }),
    body: `
      <div class="row mt-8 mb-16">
        <div class="brand-mark" style="width:44px;height:44px;border-radius:14px">${ic('heart-pulse', 23)}</div>
        <div>
          <div class="h2">Selamat datang</div>
          <div class="small muted">Satu akun untuk satu peran.</div>
        </div>
      </div>

      <div class="seg mb-16" role="tablist" aria-label="Peran masuk">
        ${Object.entries(ROLE_META).map(([k, m]) => `<button data-act="login-role" data-role="${k}" class="${role === k ? 'active' : ''}" role="tab" aria-selected="${role === k}">${m.short}</button>`).join('')}
      </div>

      <div class="card">
        <div class="row between mb-12">
          <div>
            <div class="eyebrow">Peran aktif</div>
            <div class="h3 mt-4">${ROLE_META[role].label}</div>
          </div>
          ${role === 'rt' ? chip('Kader wilayah', 'navy', 'shield') : role === 'vol' ? chip('Relawan aktif', 'ok', 'badge-check') : chip('Wali lansia', 'info', 'heart')}
        </div>
        ${content}
      </div>

      <div class="alert neutral mt-16">
        ${ic('info')}
        <div><span class="t">Sistem peringatan dini, bukan diagnosis.</span> Elderly membantu komunitas merespons lebih cepat. Kondisi medis tetap perlu diperiksa tenaga kesehatan.</div>
      </div>

      <div class="mt-16" style="height:8px"></div>
    `,
    dock: `
      <button class="btn btn-primary" data-act="login-submit">${ROLE_META[role].cta} ${ic('arrow-right')}</button>
      <button class="btn btn-ghost" data-act="login-demo">Masuk cepat dengan akun demo</button>
    `,
  });
}
reg('login', loginScreen);

/* ------------------------------------------------------------------ Login states */
function loginStatesScreen() {
  return page({
    top: topbar({ title: 'Status akses', sub: 'Contoh state masuk & verifikasi', back: true, action: 'go', backTo: 'login' }),
    body: `
      <div class="alert info mb-16">${ic('info')}<div>Empat state berikut muncul pada situasi nyata. Semua pesan menyebut langkah berikutnya, bukan hanya kode kesalahan.</div></div>

      <div class="card">
        <div class="row between mb-8">${chip('Kode tidak valid', 'danger', 'x-circle')}<span class="caption">Login Ketua RT</span></div>
        <div class="label">Kode lingkungan RT</div>
        <div class="input-wrap error">${ic('key')}<input value="SRD-RT99" aria-invalid="true" /></div>
        <div class="field-error">${ic('alert-circle')} Kode tidak dikenali. Periksa kembali atau hubungi RW setempat.</div>
        <button class="btn btn-outline mt-12" data-act="toast" data-msg="Form siap diperbaiki" style="height:44px">Perbaiki kode</button>
      </div>

      <div class="card">
        <div class="row between mb-8">${chip('Belum terdaftar', 'warn', 'clock')}<span class="caption">Login Relawan</span></div>
        <div class="row"><div class="avatar amber">AP</div><div class="grow"><div class="strong" style="font-size:13.5px">+62 812-3456-7802</div><div class="caption">Nomor belum diundang Ketua RT</div></div></div>
        <div class="alert warn mt-12">${ic('info')}<div>Akses relawan diberikan oleh Ketua RT. Minta Pak Hendra menambahkan nomor Anda di menu Tim relawan.</div></div>
        <button class="btn btn-outline mt-12" data-act="toast" data-msg="Permintaan akses dikirim ke Ketua RT" style="height:44px">Minta akses ke Ketua RT</button>
      </div>

      <div class="card">
        <div class="row between mb-8">${chip('Verifikasi diproses', 'info', 'refresh')}<span class="caption">Login Relawan</span></div>
        <div class="row"><div class="avatar slate">BS</div><div class="grow"><div class="strong" style="font-size:13.5px">Pak Bambang Sutrisno</div><div class="caption">Blok C · menunggu persetujuan</div></div></div>
        <div class="alert info mt-12">${ic('clock')}<div>Verifikasi biasanya selesai &lt; 15 menit pada jam kerja. Anda akan menerima WhatsApp saat aktif.</div></div>
        <button class="btn btn-soft mt-12" data-act="toast" data-msg="Status diperbarui: masih menunggu" style="height:44px">Cek status verifikasi</button>
      </div>

      <div class="card">
        <div class="row between mb-8">${chip('Gagal masuk', 'danger', 'alert-triangle')}<span class="caption">Keluarga</span></div>
        <div class="alert danger">${ic('alert-circle')}<div>Kode undangan sudah kedaluwarsa. Minta Ketua RT mengirim ulang kode keluarga.</div></div>
        <div class="row mt-12">
          <button class="btn btn-outline btn-sm" data-act="toast" data-msg="Kode baru diminta ke Ketua RT" style="height:40px">Minta kode baru</button>
          <button class="btn btn-ghost btn-sm" data-act="go" data-target="login" style="height:40px">Kembali</button>
        </div>
      </div>

      <div class="card">
        <div class="row between mb-8">${chip('OTP salah / kedaluwarsa', 'warn', 'clock')}<span class="caption">Tambah relawan</span></div>
        <div class="row" style="gap:8px">
          ${[2, 4, 8, 1].map((n) => `<div class="input-wrap" style="flex:1;justify-content:center;min-height:52px;border-color:${n === 8 ? 'var(--danger)' : 'var(--border)'}"><span class="mono strong">${n}</span></div>`).join('')}
          <div class="input-wrap" style="flex:1;justify-content:center;min-height:52px"><span class="muted">—</span></div>
        </div>
        <div class="field-error">${ic('alert-circle')} OTP tidak cocok. Kirim ulang kode baru dalam 00.24.</div>
        <button class="btn btn-outline mt-12" data-act="toast" data-msg="OTP baru dikirim ke WhatsApp" style="height:44px">Kirim ulang OTP</button>
      </div>

      <div class="alert neutral mt-16">${ic('shield')}<div><span class="t">Kode dan OTP tidak ditampilkan di log.</span> Semua percobaan masuk dicatat untuk keamanan wilayah.</div></div>
    `,
  });
}
reg('login-states', loginStatesScreen);

/* ------------------------------------------------------------------ Actions */
Object.assign(Actions, {
  'login-role': (d) => { state.loginRole = d.role; paint(); },
  'login-submit': () => {
    if (state.loginRole === 'rt') resetTo('rt-home');
    else if (state.loginRole === 'vol') resetTo('vol-home');
    else resetTo('fam-home');
  },
  'login-demo': () => {
    const map = { rt: 'rt-home', vol: 'vol-home', fam: 'fam-home' };
    toast('Masuk sebagai akun demo', 'ok');
    setTimeout(() => resetTo(map[state.loginRole]), 350);
  },
  'area-unregistered': () => {
    confirmDialog({
      icon: 'map-pin', tone: 'info', title: 'Lingkungan belum terdaftar?',
      desc: 'Hubungi RW atau kader kelurahan untuk membuat kode lingkungan. Setelah terdaftar, kode RT akan dikirim ke WhatsApp Anda.',
      confirm: 'Hubungi RW', action: 'toast-rw', cancel: 'Tutup',
    });
  },
  'toast-rw': () => { closeOverlay(); toast('Membuka WhatsApp RW 02', 'info'); },
  'family-help': () => {
    confirmDialog({
      icon: 'help-circle', tone: 'info', title: 'Kode undangan keluarga',
      desc: 'Kode dikirim Ketua RT ke WhatsApp wali saat pendaftaran lansia. Jika tidak ditemukan, minta Pak Hendra mengirim ulang dari Pengaturan wilayah.',
      confirm: 'Mengerti', action: 'close-overlay', cancel: 'Tutup',
    });
  },
});
