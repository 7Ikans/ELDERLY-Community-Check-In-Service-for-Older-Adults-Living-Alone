import {
  AlertState,
  AlertType,
  CheckInStatus,
  MonitoringMode,
  PrismaClient,
  Role,
  VitalStatusColor,
} from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  const now = new Date();
  const expiresIn30Days = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);

  // 1. 3 Demo Users (ADMIN_RT, VOLUNTEER, FAMILY)
  const adminRt = await prisma.user.upsert({
    where: { id: 'demo-admin-rt' },
    update: {
      name: 'Pak Budi Santoso',
      role: Role.ADMIN_RT,
      phone: '081234560001',
      rtId: 'RT-01',
      microCluster: null,
      isUnavailable: false,
    },
    create: {
      id: 'demo-admin-rt',
      name: 'Pak Budi Santoso',
      role: Role.ADMIN_RT,
      phone: '081234560001',
      rtId: 'RT-01',
      microCluster: null,
      isUnavailable: false,
    },
  });

  const volunteer = await prisma.user.upsert({
    where: { id: 'demo-volunteer' },
    update: {
      name: 'Mbak Siti Aminah',
      role: Role.VOLUNTEER,
      phone: '081234560002',
      rtId: 'RT-01',
      microCluster: 'Klaster A',
      isUnavailable: false,
    },
    create: {
      id: 'demo-volunteer',
      name: 'Mbak Siti Aminah',
      role: Role.VOLUNTEER,
      phone: '081234560002',
      rtId: 'RT-01',
      microCluster: 'Klaster A',
      isUnavailable: false,
    },
  });

  const family = await prisma.user.upsert({
    where: { id: 'demo-family' },
    update: {
      name: 'Mas Andi Wijaya',
      role: Role.FAMILY,
      phone: '081234560003',
      rtId: 'RT-01',
      microCluster: null,
      isUnavailable: false,
    },
    create: {
      id: 'demo-family',
      name: 'Mas Andi Wijaya',
      role: Role.FAMILY,
      phone: '081234560003',
      rtId: 'RT-01',
      microCluster: null,
      isUnavailable: false,
    },
  });

  // 2. 3 Dummy Elders
  const elder1 = await prisma.elder.upsert({
    where: { id: 'elder-1' },
    update: {
      rtId: 'RT-01',
      name: 'Ibu Sumarni',
      age: 72,
      address: 'Jl. Melati No. 12',
      houseNumber: '12',
      microCluster: 'Klaster A',
      medicalHistory: 'Catatan keluarga: riwayat tekanan darah cenderung tinggi & nyeri sendi lutut',
      notes: 'Suka dikunjungi pagi hari sekitar pukul 08.00.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: family.id,
      primaryVolunteerId: volunteer.id,
    },
    create: {
      id: 'elder-1',
      rtId: 'RT-01',
      name: 'Ibu Sumarni',
      age: 72,
      address: 'Jl. Melati No. 12',
      houseNumber: '12',
      microCluster: 'Klaster A',
      medicalHistory: 'Catatan keluarga: riwayat tekanan darah cenderung tinggi & nyeri sendi lutut',
      notes: 'Suka dikunjungi pagi hari sekitar pukul 08.00.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: family.id,
      primaryVolunteerId: volunteer.id,
    },
  });

  const elder2 = await prisma.elder.upsert({
    where: { id: 'elder-2' },
    update: {
      rtId: 'RT-01',
      name: 'Pak Hardjo',
      age: 78,
      address: 'Jl. Melati No. 15',
      houseNumber: '15',
      microCluster: 'Klaster A',
      medicalHistory: 'Catatan keluarga: rutin kontrol gula darah dan obat pagi',
      notes: 'Pendengaran agak berkurang, ketuk pintu agak keras.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.KUNING,
      familyUserId: null,
      primaryVolunteerId: volunteer.id,
    },
    create: {
      id: 'elder-2',
      rtId: 'RT-01',
      name: 'Pak Hardjo',
      age: 78,
      address: 'Jl. Melati No. 15',
      houseNumber: '15',
      microCluster: 'Klaster A',
      medicalHistory: 'Catatan keluarga: rutin kontrol gula darah dan obat pagi',
      notes: 'Pendengaran agak berkurang, ketuk pintu agak keras.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.KUNING,
      familyUserId: null,
      primaryVolunteerId: volunteer.id,
    },
  });

  const elder3 = await prisma.elder.upsert({
    where: { id: 'elder-3' },
    update: {
      rtId: 'RT-01',
      name: 'Ibu Kartini',
      age: 69,
      address: 'Jl. Kenanga No. 4',
      houseNumber: '4',
      microCluster: 'Klaster B',
      medicalHistory: 'Catatan keluarga: sering mengeluh tidak nyaman di lambung bila telat makan',
      notes: 'Sementara menggunakan Mode Kontingensi (Kunjungan Saja).',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.CONTINGENCY_VISIT_ONLY,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: null,
      primaryVolunteerId: null,
    },
    create: {
      id: 'elder-3',
      rtId: 'RT-01',
      name: 'Ibu Kartini',
      age: 69,
      address: 'Jl. Kenanga No. 4',
      houseNumber: '4',
      microCluster: 'Klaster B',
      medicalHistory: 'Catatan keluarga: sering mengeluh tidak nyaman di lambung bila telat makan',
      notes: 'Sementara menggunakan Mode Kontingensi (Kunjungan Saja).',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.CONTINGENCY_VISIT_ONLY,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: null,
      primaryVolunteerId: null,
    },
  });

  // 3. Devices
  await prisma.device.upsert({
    where: { deviceId: 'BAND-001' },
    update: {
      elderId: elder1.id,
      isOnline: true,
      lastSeenAt: now,
      battery: 85,
      charging: false,
      worn: true,
      wifiProvisioned: true,
      pairedAt: now,
    },
    create: {
      id: 'device-1',
      deviceId: 'BAND-001',
      elderId: elder1.id,
      isOnline: true,
      lastSeenAt: now,
      battery: 85,
      charging: false,
      worn: true,
      wifiProvisioned: true,
      pairedAt: now,
    },
  });

  await prisma.device.upsert({
    where: { deviceId: 'BAND-002' },
    update: {
      elderId: elder2.id,
      isOnline: true,
      lastSeenAt: now,
      battery: 62,
      charging: false,
      worn: true,
      wifiProvisioned: true,
      pairedAt: now,
    },
    create: {
      id: 'device-2',
      deviceId: 'BAND-002',
      elderId: elder2.id,
      isOnline: true,
      lastSeenAt: now,
      battery: 62,
      charging: false,
      worn: true,
      wifiProvisioned: true,
      pairedAt: now,
    },
  });

  // 4. Default Clinical Baseline Thresholds (7 hari pertama)
  for (const elder of [elder1, elder2, elder3]) {
    await prisma.threshold.upsert({
      where: { elderId: elder.id },
      update: {
        spo2Min: 95,
        bpmMin: 60,
        bpmMax: 100,
        skinTempMin: 32.0,
        skinTempMax: 35.0,
        usingGeneralBaseline: true,
      },
      create: {
        elderId: elder.id,
        spo2Min: 95,
        bpmMin: 60,
        bpmMax: 100,
        skinTempMin: 32.0,
        skinTempMax: 35.0,
        usingGeneralBaseline: true,
      },
    });
  }

  // 5. Vital Logs
  await prisma.vitalLog.upsert({
    where: { id: 'vital-demo-1' },
    update: {
      elderId: elder1.id,
      deviceId: 'BAND-001',
      seq: 1001,
      bpm: 76,
      spo2: 97,
      temp: 34.1,
      signalQuality: 3,
      battery: 85,
      charging: false,
      worn: true,
      statusColor: VitalStatusColor.HIJAU,
      recordedAt: now,
    },
    create: {
      id: 'vital-demo-1',
      elderId: elder1.id,
      deviceId: 'BAND-001',
      seq: 1001,
      bpm: 76,
      spo2: 97,
      temp: 34.1,
      signalQuality: 3,
      battery: 85,
      charging: false,
      worn: true,
      statusColor: VitalStatusColor.HIJAU,
      recordedAt: now,
    },
  });

  await prisma.vitalLog.upsert({
    where: { id: 'vital-demo-2' },
    update: {
      elderId: elder2.id,
      deviceId: 'BAND-002',
      seq: 1002,
      bpm: 104,
      spo2: 94,
      temp: 35.2,
      signalQuality: 3,
      battery: 62,
      charging: false,
      worn: true,
      statusColor: VitalStatusColor.KUNING,
      recordedAt: now,
    },
    create: {
      id: 'vital-demo-2',
      elderId: elder2.id,
      deviceId: 'BAND-002',
      seq: 1002,
      bpm: 104,
      spo2: 94,
      temp: 35.2,
      signalQuality: 3,
      battery: 62,
      charging: false,
      worn: true,
      statusColor: VitalStatusColor.KUNING,
      recordedAt: now,
    },
  });

  // 6. Check-Ins
  await prisma.checkIn.upsert({
    where: { id: 'checkin-demo-1' },
    update: {
      elderId: elder1.id,
      volunteerId: volunteer.id,
      consciousResponsive: true,
      foodMedicineOk: true,
      complaints: 'Tidak ada keluhan, sarapan sudah dimakan.',
      status: CheckInStatus.AMAN,
      photoUrl: '/uploads/demo-checkin-sumarni.jpg',
      noPhotoReason: null,
      photoExpiresAt: expiresIn30Days,
    },
    create: {
      id: 'checkin-demo-1',
      elderId: elder1.id,
      volunteerId: volunteer.id,
      consciousResponsive: true,
      foodMedicineOk: true,
      complaints: 'Tidak ada keluhan, sarapan sudah dimakan.',
      status: CheckInStatus.AMAN,
      photoUrl: '/uploads/demo-checkin-sumarni.jpg',
      noPhotoReason: null,
      photoExpiresAt: expiresIn30Days,
    },
  });

  await prisma.checkIn.upsert({
    where: { id: 'checkin-demo-2' },
    update: {
      elderId: elder2.id,
      volunteerId: volunteer.id,
      consciousResponsive: true,
      foodMedicineOk: true,
      complaints: 'Merasa agak lelah setelah berjalan di teras.',
      status: CheckInStatus.BUTUH_PERHATIAN,
      photoUrl: null,
      noPhotoReason: 'Lansia sedang beristirahat',
      photoExpiresAt: null,
    },
    create: {
      id: 'checkin-demo-2',
      elderId: elder2.id,
      volunteerId: volunteer.id,
      consciousResponsive: true,
      foodMedicineOk: true,
      complaints: 'Merasa agak lelah setelah berjalan di teras.',
      status: CheckInStatus.BUTUH_PERHATIAN,
      photoUrl: null,
      noPhotoReason: 'Lansia sedang beristirahat',
      photoExpiresAt: null,
    },
  });

  await prisma.checkIn.upsert({
    where: { id: 'checkin-demo-3' },
    update: {
      elderId: elder3.id,
      volunteerId: adminRt.id,
      consciousResponsive: true,
      foodMedicineOk: true,
      complaints: 'Kondisi baik, kunjungan rutin oleh kader.',
      status: CheckInStatus.AMAN,
      photoUrl: '/uploads/demo-checkin-kartini.jpg',
      noPhotoReason: null,
      photoExpiresAt: expiresIn30Days,
    },
    create: {
      id: 'checkin-demo-3',
      elderId: elder3.id,
      volunteerId: adminRt.id,
      consciousResponsive: true,
      foodMedicineOk: true,
      complaints: 'Kondisi baik, kunjungan rutin oleh kader.',
      status: CheckInStatus.AMAN,
      photoUrl: '/uploads/demo-checkin-kartini.jpg',
      noPhotoReason: null,
      photoExpiresAt: expiresIn30Days,
    },
  });

  // 7. Sample Non-Diagnostic Early Warning Alert
  await prisma.alert.upsert({
    where: { id: 'alert-demo-1' },
    update: {
      elderId: elder2.id,
      type: AlertType.MEDICAL_EARLY_WARNING,
      state: AlertState.SEARCHING,
      title: 'Indikasi peningkatan detak jantung & penurunan ringan SpO2',
      description: 'Peringatan dini non-diagnostik: disarankan pengecekan fisik oleh relawan piket.',
      vitalSnapshot: { bpm: 104, spo2: 94, temp: 35.2 },
      escalationLevel: 0,
    },
    create: {
      id: 'alert-demo-1',
      elderId: elder2.id,
      type: AlertType.MEDICAL_EARLY_WARNING,
      state: AlertState.SEARCHING,
      title: 'Indikasi peningkatan detak jantung & penurunan ringan SpO2',
      description: 'Peringatan dini non-diagnostik: disarankan pengecekan fisik oleh relawan piket.',
      vitalSnapshot: { bpm: 104, spo2: 94, temp: 35.2 },
      escalationLevel: 0,
    },
  });

  // 8. Emergency Contact for Ibu Sumarni
  await prisma.emergencyContact.upsert({
    where: { id: 'ec-demo-1' },
    update: {
      elderId: elder1.id,
      name: 'Mas Andi Wijaya',
      relation: 'Anak Kandung',
      phone: '081234560003',
      consentApproved: true,
    },
    create: {
      id: 'ec-demo-1',
      elderId: elder1.id,
      name: 'Mas Andi Wijaya',
      relation: 'Anak Kandung',
      phone: '081234560003',
      consentApproved: true,
    },
  });

  console.log('Seed demo selesai:', {
    users: [adminRt.id, volunteer.id, family.id],
    elders: [elder1.id, elder2.id, elder3.id],
  });
}

main()
  .catch((error) => {
    console.error('Gagal melakukan seed:', error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
