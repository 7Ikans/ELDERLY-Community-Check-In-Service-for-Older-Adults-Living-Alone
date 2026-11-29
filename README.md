# Elderly — Community Check-In & Zero-Interaction Smartband Berbasis IoT

> **Hackathon STACK 2026 — Case 2: Stronger Communities and Everyday Services**  
> **Tim:** Kata Kendal namanya (S1 Informatika, FSM Universitas Diponegoro)

**Elderly** adalah ekosistem pemantauan lansia berusia 60+ yang tinggal sendiri di tingkat Rukun Tetangga (RT). Solusi ini menggabungkan **Kunjungan Check-In Berkala oleh Relawan Tetangga** (pemantauan fisik & sosial) dengan **Zero-Interaction Smartband** berbasis IoT (penjagaan otomatis 24/7) tanpa mengharuskan lansia mengoperasikan *smartphone* sama sekali.

> **Disclaimer Non-Diagnostik:** Sistem ini merupakan prototipe pemantauan komunitas dan peringatan dini (*early warning*), **bukan alat diagnostik medis**. Segala indikasi anomali harus ditindaklanjuti dengan pengecekan fisik atau tenaga medis/layanan darurat.

---

## Fitur Utama

### 1. Community Check-In Rounds (Sisi Komunitas RT)
- **Mikro-Klaster & Duty Roster:** Pembagian 2–3 rumah terdekat per relawan lengkap dengan jadwal piket utama, relawan cadangan, dan fitur *toggle* `Unavailable` untuk pengalihan otomatis.
- **Verifikasi Live Camera Only:** Pengisian *checklist* observasi singkat disertai foto langsung dari kamera (*tanpa akses galeri*) ber-*timestamp* server yang hanya dapat dilihat secara tertutup oleh Ketua RT/Kader dan Keluarga.
- **Privasi & Martabat Lansia:** Tersedia opsi laporan tanpa foto dengan alasan singkat (mis. lansia sedang beristirahat), *data minimization* untuk relawan, serta kebijakan *auto-delete* foto otomatis (7 atau 30 hari).
- **Missed Check-In Escalation:** Pengingat dan eskalasi otomatis bila jadwal kunjungan terlewat.

### 2. Zero-Interaction Smartband & Live Dispatch 24/7
- **Gelang Pintar Pasif (*Real Hardware*):** Tanpa layar dan tombol, diwujudkan dalam prototipe fisik *stacked dual-deck pre-case* ($3.5 \times 5.0 \times 2.0\text{ cm}$) dengan busa EVA $2\text{ mm}$ untuk kontak optik yang stabil.
- **Alarm Simultan Live Dispatch (3-State):** Saat terdeteksi indikasi jatuh atau anomali tanda vital, HP Relawan Piket berbunyi prioritas tinggi dan HP Keluarga bergetar terus-menerus:
  - `SEARCHING`: Menampilkan status *"Mencari Relawan Terdekat..."*, alamat, nilai vital, tombol redam, tombol pintas Telepon/WA (Ketua RT, Tetangga, 112), dan opsi *"Saya Tangani Sendiri"*.
  - `CLAIMED`: Relawan mengklaim kasus; getaran di HP Keluarga berhenti dan layar berubah menjadi *"Ditangani oleh [Nama Relawan] — Menuju Lokasi"*.
  - `RESOLVED`: Relawan wajib mengisi hasil kunjungan (*visit outcome*) untuk menutup kasus.
- **Eskalasi Berjenjang (3 Menit):** Bila belum diklaim dalam 3 menit, sistem memperluas eskalasi via FCM dan WhatsApp/Telegram ke Relawan Cadangan $\rightarrow$ Ketua RT/Kader.
- **Hard Safety Guardrails:** Validasi batas aman ganda (*client* & *server*): $\text{SpO}_2 \ge 88\%$, $\text{BPM } 40\text{--}130$, dan suhu kulit maks. $37.5^\circ\text{C}$ (dengan acuan awal 7 hari suhu kulit pergelangan $32.0\text{--}35.0^\circ\text{C}$).
- **Deteksi Gangguan Perlindungan:** Buzzer *Find My Band* aktif bila gelang dilepas $> 15$ menit (saat tidak diisi daya), serta deteksi gelang *offline* ($> 10$ menit) menggunakan MQTT *Last Will & Testament*.

---

## Tech Stack & Arsitektur

Sistem dibagi menjadi empat lapisan (*Device*, *Transport*, *Processing/Backend*, dan *Application*):

- **Firmware (IoT Node):** ESP32-C3 SuperMini (C++ / Arduino Framework), `WiFiClientSecure`, `PubSubClient` (MQTT TLS), `SparkFun MAX3010x` (MAX30102), `Adafruit MPU6050`, `DallasTemperature` (DS18B20), `RTClib` (DS3231).
- **Transport Protocol:** MQTT over TLS Port `8883` (QoS 1 & Last Will via HiveMQ Cloud) dan WebSocket (`ws`) + REST API (Server $\leftrightarrow$ Mobile).
- **Backend Engine:** Node.js (TypeScript, Express.js), Prisma ORM, PostgreSQL (Docker Container), MQTT Client, WebSocket Server (`ws`), Firebase Admin SDK (FCM), dan integrasi WhatsApp / `node-telegram-bot-api`.
- **Mobile App:** Flutter, Riverpod (*State Management*), `web_socket_channel`, `fl_chart`, `http`, `flutter_secure_storage`, `camera` (*Live Camera Only*), `firebase_messaging`, `mobile_scanner`.

---

## Pemetaan Pin Perangkat Keras (ESP32-C3 SuperMini)

| Pin ESP32-C3 | Sinyal / Bus | Komponen Terhubung | Catatan Teknis |
| :--- | :--- | :--- | :--- |
| `GPIO6` | `I2C_SDA` | MAX30102 (`0x57`), RTC DS3231 (`0x68`), MPU6050 (`0x69`) | Bus I2C bersama |
| `GPIO7` | `I2C_SCL` | MAX30102 (`0x57`), RTC DS3231 (`0x68`), MPU6050 (`0x69`) | Bus I2C bersama |
| `GPIO10` | `ONEWIRE_DATA` | DS18B20 Probe 1m (`DQ`) | Resistor *pull-up* $4.7\text{ k}\Omega$ ke $3.3\text{ V}$ |
| `GPIO3` | `MPU_INT` | MPU6050 (`INT`) | Interupsi deteksi jatuh cepat |
| `GPIO4` | `BUZZER_SIG` | Buzzer | Aktuator *Find My Band* (dilepas $> 15$ menit) |
| `5V` & `3V3` | Power Rail | Jalur suplai & decoupling | 2x Kapasitor decoupling $10\text{ }\mu\text{F}$ (bent flat) |

> **Mitigasi Konflik Alamat I2C:** Pin `AD0` pada MPU6050 dihubungkan ke $3.3\text{ V}$ agar alamat berpindah dari `0x68` ke `0x69` (menghindari bentrok dengan DS3231). Alamat EEPROM AT24C32 bawaan modul DS3231 digeser melalui *solder bridge* `A0–A2` agar tidak bentrok dengan MAX30102 (`0x57`).

---

## Topik & Payload MQTT

Semua komunikasi perangkat menggunakan **MQTT over TLS (Port 8883)** dengan **QoS 1**.

- `lansia/{device_id}/telemetry` — Data tanda vital berkala.
- `lansia/{device_id}/event` — Kandidat insiden jatuh atau peringatan perangkat.
- `lansia/{device_id}/status` — Status koneksi (*Last Will* untuk status *offline*).

**Contoh Payload Telemetri:**
```json
{
  "device_id": "BAND-001",
  "seq": 1042,
  "ts": "2026-10-11T08:30:15Z",
  "bpm": 78,
  "spo2": 97,
  "temp": 34.2,
  "signal_quality": 3,
  "battery": 82,
  "charging": false,
  "worn": true
}
```

**Contoh Payload Event Jatuh:**
```json
{
  "device_id": "BAND-001",
  "seq": 1043,
  "ts": "2026-10-11T08:31:02Z",
  "event": "fall_candidate",
  "peak_g": 3.4,
  "still_duration_s": 12,
  "pre_bpm": 76,
  "post_bpm": 104
}
```

*(Catatan: `signal_quality` bernilai $0\text{--}3$; hanya nilai $\ge 2$ yang diproses oleh Alert Engine.)*

---

## Struktur Repositori

```text
elderly/
├── firmware/          # Kode ESP32-C3 SuperMini (Arduino / PlatformIO)
├── backend/           # Node.js (TypeScript, Express, Prisma, MQTT, WebSocket)
├── mobile/            # Aplikasi Flutter (Riverpod, Live Camera, Live Dispatch)
├── docs/              # Skematik EasyEDA, blueprint pre-case, diagram arsitektur & SRS
└── docker-compose.yml # PostgreSQL container untuk pengembangan lokal
```

---

## Panduan Instalasi & Menjalankan Proyek

### 1. Prasyarat
- Docker & Docker Compose
- Node.js $\ge 18$ & npm/pnpm
- Flutter SDK $\ge 3.x$
- Arduino IDE atau PlatformIO (untuk *flashing* ESP32-C3)
- Akun HiveMQ Cloud (MQTT Broker TLS) & Firebase (FCM)

### 2. Menjalankan Database (PostgreSQL via Docker)
```bash
docker compose up -d
```

### 3. Menjalankan Backend
```bash
cd backend
cp .env.example .env
# Lengkapi konfigurasi DATABASE_URL, MQTT_BROKER_URL, MQTT_USER, MQTT_PASS, JWT_SECRET, FCM/WA token

npm install
npx prisma migrate dev
npx prisma db seed
npm run dev
```

### 4. Menjalankan Aplikasi Mobile (Flutter)
```bash
cd mobile
flutter pub get
# Pastikan base URL API & WebSocket pada konfigurasi environment sudah mengarah ke backend lokal/staging
flutter run
```

### 5. Upload Firmware ESP32-C3
1. Buka folder `firmware/` di Arduino IDE / PlatformIO.
2. Pilih board **ESP32C3 Dev Module** (aktifkan *USB CDC On Boot* bila ingin melihat Serial Monitor via USB-C).
3. Sesuaikan kredensial WiFi (atau gunakan BLE Provisioning) serta kredensial **HiveMQ Cloud TLS (Port 8883)** pada berkas konfigurasi.
4. *Compile* dan *upload* ke ESP32-C3 SuperMini.

---

## Tim Pengembang

**Tim Kata Kendal namanya — S1 Informatika, Universitas Diponegoro**

| Nama | NIM |
| :--- | :--- |
| Romualdus Yoas Wicaksono | 24060124120046 |
| Ilham Muhammad Raffi | 24060124140198 |
| Yustinus Hendi Setyawan | 24060124130114 |
| Revanska Muhammad Athallah | 24060124140129 |