import {
  AlertState,
  AlertType,
  CheckInStatus,
  DeviceStatus,
  MonitoringMode,
  PrismaClient,
  Role,
  VitalStatusColor,
} from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  const now = new Date();
  const expiresIn30Days = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);

  // 1. Demo Users (ADMIN_RT, 2 VOLUNTEER: Utama & Cadangan, FAMILY)
  const adminRt = await prisma.user.upsert({
    where: { id: 'demo-admin-rt' },
    update: {
      name: 'Pak Budi Santoso',
      role: Role.ADMIN_RT,
      phone: '081234560001',
      rtId: 'RT-01',
      microCluster: null,
      isAvailable: true,
      isUnavailable: false,
    },
    create: {
      id: 'demo-admin-rt',
      name: 'Pak Budi Santoso',
      role: Role.ADMIN_RT,
      phone: '081234560001',
      rtId: 'RT-01',
      microCluster: null,
      isAvailable: true,
      isUnavailable: false,
    },
  });

  const volunteerPrimary = await prisma.user.upsert({
    where: { id: 'demo-volunteer' },
    update: {
      name: 'Mbak Siti Aminah',
      role: Role.VOLUNTEER,
      phone: '081234560002',
      rtId: 'RT-01',
      microCluster: 'Klaster A',
      isAvailable: true,
      isUnavailable: false,
    },
    create: {
      id: 'demo-volunteer',
      name: 'Mbak Siti Aminah',
      role: Role.VOLUNTEER,
      phone: '081234560002',
      rtId: 'RT-01',
      microCluster: 'Klaster A',
      isAvailable: true,
      isUnavailable: false,
    },
  });

  const volunteerBackup = await prisma.user.upsert({
    where: { id: 'demo-volunteer-backup' },
    update: {
      name: 'Pak Joko Susilo',
      role: Role.VOLUNTEER,
      phone: '081234560004',
      rtId: 'RT-01',
      microCluster: 'Klaster B',
      isAvailable: true,
      isUnavailable: false,
    },
    create: {
      id: 'demo-volunteer-backup',
      name: 'Pak Joko Susilo',
      role: Role.VOLUNTEER,
      phone: '081234560004',
      rtId: 'RT-01',
      microCluster: 'Klaster B',
      isAvailable: true,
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
      isAvailable: true,
      isUnavailable: false,
    },
    create: {
      id: 'demo-family',
      name: 'Mas Andi Wijaya',
      role: Role.FAMILY,
      phone: '081234560003',
      rtId: 'RT-01',
      microCluster: null,
      isAvailable: true,
      isUnavailable: false,
    },
  });

  // 2. Micro-Clusters (2–3 rumah per klaster)
  const clusterA = await prisma.microCluster.upsert({
    where: { id: 'cluster-a' },
    update: {
      rtId: 'RT-01',
      name: 'Klaster A',
      areaNote: 'Gang Melati (No. 12–15)',
    },
    create: {
      id: 'cluster-a',
      rtId: 'RT-01',
      name: 'Klaster A',
      areaNote: 'Gang Melati (No. 12–15)',
    },
  });

  const clusterB = await prisma.microCluster.upsert({
    where: { id: 'cluster-b' },
    update: {
      rtId: 'RT-01',
      name: 'Klaster B',
      areaNote: 'Gang Kenanga (No. 4)',
    },
    create: {
      id: 'cluster-b',
      rtId: 'RT-01',
      name: 'Klaster B',
      areaNote: 'Gang Kenanga (No. 4)',
    },
  });

  // 3. Dummy Elders linked to MicroClusters & Primary/Backup Volunteers
  const elder1 = await prisma.elder.upsert({
    where: { id: 'elder-1' },
    update: {
      rtId: 'RT-01',
      name: 'Ibu Sumarni',
      age: 72,
      address: 'Jl. Melati No. 12',
      houseNumber: '12',
      microCluster: clusterA.name,
      microClusterId: clusterA.id,
      medicalHistory: 'Catatan keluarga: riwayat tekanan darah cenderung tinggi & nyeri sendi lutut',
      notes: 'Suka dikunjungi pagi hari sekitar pukul 08.00.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: family.id,
      primaryVolunteerId: volunteerPrimary.id,
      backupVolunteerId: volunteerBackup.id,
    },
    create: {
      id: 'elder-1',
      rtId: 'RT-01',
      name: 'Ibu Sumarni',
      age: 72,
      address: 'Jl. Melati No. 12',
      houseNumber: '12',
      microCluster: clusterA.name,
      microClusterId: clusterA.id,
      medicalHistory: 'Catatan keluarga: riwayat tekanan darah cenderung tinggi & nyeri sendi lutut',
      notes: 'Suka dikunjungi pagi hari sekitar pukul 08.00.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: family.id,
      primaryVolunteerId: volunteerPrimary.id,
      backupVolunteerId: volunteerBackup.id,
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
      microCluster: clusterA.name,
      microClusterId: clusterA.id,
      medicalHistory: 'Catatan keluarga: rutin kontrol gula darah dan obat pagi',
      notes: 'Pendengaran agak berkurang, ketuk pintu agak keras.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.KUNING,
      familyUserId: null,
      primaryVolunteerId: volunteerPrimary.id,
      backupVolunteerId: volunteerBackup.id,
    },
    create: {
      id: 'elder-2',
      rtId: 'RT-01',
      name: 'Pak Hardjo',
      age: 78,
      address: 'Jl. Melati No. 15',
      houseNumber: '15',
      microCluster: clusterA.name,
      microClusterId: clusterA.id,
      medicalHistory: 'Catatan keluarga: rutin kontrol gula darah dan obat pagi',
      notes: 'Pendengaran agak berkurang, ketuk pintu agak keras.',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.SMARTBAND,
      currentStatusColor: VitalStatusColor.KUNING,
      familyUserId: null,
      primaryVolunteerId: volunteerPrimary.id,
      backupVolunteerId: volunteerBackup.id,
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
      microCluster: clusterB.name,
      microClusterId: clusterB.id,
      medicalHistory: 'Catatan keluarga: sering mengeluh tidak nyaman di lambung bila telat makan',
      notes: 'Sementara menggunakan Mode Kontingensi (Kunjungan Saja).',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.CONTINGENCY_VISIT_ONLY,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: null,
      primaryVolunteerId: volunteerBackup.id,
      backupVolunteerId: volunteerPrimary.id,
    },
    create: {
      id: 'elder-3',
      rtId: 'RT-01',
      name: 'Ibu Kartini',
      age: 69,
      address: 'Jl. Kenanga No. 4',
      houseNumber: '4',
      microCluster: clusterB.name,
      microClusterId: clusterB.id,
      medicalHistory: 'Catatan keluarga: sering mengeluh tidak nyaman di lambung bila telat makan',
      notes: 'Sementara menggunakan Mode Kontingensi (Kunjungan Saja).',
      explicitConsent: true,
      consentGivenAt: now,
      monitoringMode: MonitoringMode.CONTINGENCY_VISIT_ONLY,
      currentStatusColor: VitalStatusColor.HIJAU,
      familyUserId: null,
      primaryVolunteerId: volunteerBackup.id,
      backupVolunteerId: volunteerPrimary.id,
    },
  });

  // 4. Duty Roster (Jadwal Piket & Urutan Relawan Utama -> Relawan Cadangan)
  await prisma.dutyRoster.upsert({
    where: { id: 'roster-cluster-a-pagi' },
    update: {
      rtId: 'RT-01',
      microClusterId: clusterA.id,
      scheduleLabel: 'Kunjungan Pagi',
      visitWindowStart: '07:00',
      visitWindowEnd: '10:00',
      visitDays: 'Setiap Hari',
      primaryVolunteerId: volunteerPrimary.id,
      backupVolunteerId: volunteerBackup.id,
      activeVolunteerId: volunteerPrimary.id,
      isRedirected: false,
      redirectedAt: null,
      redirectReason: null,
    },
    create: {
      id: 'roster-cluster-a-pagi',
      rtId: 'RT-01',
      microClusterId: clusterA.id,
      scheduleLabel: 'Kunjungan Pagi',
      visitWindowStart: '07:00',
      visitWindowEnd: '10:00',
      visitDays: 'Setiap Hari',
      primaryVolunteerId: volunteerPrimary.id,
      backupVolunteerId: volunteerBackup.id,
      activeVolunteerId: volunteerPrimary.id,
      isRedirected: false,
      redirectedAt: null,
      redirectReason: null,
    },
  });

  await prisma.dutyRoster.upsert({
    where: { id: 'roster-cluster-b-sore' },
    update: {
      rtId: 'RT-01',
      microClusterId: clusterB.id,
      scheduleLabel: 'Kunjungan Sore',
      visitWindowStart: '15:30',
      visitWindowEnd: '17:30',
      visitDays: 'Setiap Hari',
      primaryVolunteerId: volunteerBackup.id,
      backupVolunteerId: volunteerPrimary.id,
      activeVolunteerId: volunteerBackup.id,
      isRedirected: false,
      redirectedAt: null,
      redirectReason: null,
    },
    create: {
      id: 'roster-cluster-b-sore',
      rtId: 'RT-01',
      microClusterId: clusterB.id,
      scheduleLabel: 'Kunjungan Sore',
      visitWindowStart: '15:30',
      visitWindowEnd: '17:30',
      visitDays: 'Setiap Hari',
      primaryVolunteerId: volunteerBackup.id,
      backupVolunteerId: volunteerPrimary.id,
      activeVolunteerId: volunteerBackup.id,
      isRedirected: false,
      redirectedAt: null,
      redirectReason: null,
    },
  });

  // 5. Devices
  await prisma.device.upsert({
    where: { deviceId: 'BAND-001' },
    update: {
      elderId: elder1.id,
      status: DeviceStatus.ONLINE,
      isOnline: true,
      isPaired: true,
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
      status: DeviceStatus.ONLINE,
      isOnline: true,
      isPaired: true,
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
      status: DeviceStatus.ONLINE,
      isOnline: true,
      isPaired: true,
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
      status: DeviceStatus.ONLINE,
      isOnline: true,
      isPaired: true,
      lastSeenAt: now,
      battery: 62,
      charging: false,
      worn: true,
      wifiProvisioned: true,
      pairedAt: now,
    },
  });

  // 6. Default Clinical Baseline Thresholds (7 hari pertama)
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

  // 7. Vital Logs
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

  // 8. Check-Ins
  await prisma.checkIn.upsert({
    where: { id: 'checkin-demo-1' },
    update: {
      elderId: elder1.id,
      volunteerId: volunteerPrimary.id,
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
      volunteerId: volunteerPrimary.id,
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
      volunteerId: volunteerPrimary.id,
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
      volunteerId: volunteerPrimary.id,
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

  // 9. Sample Non-Diagnostic Early Warning Alert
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

  // 10. Emergency Contact for Ibu Sumarni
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
    users: [adminRt.id, volunteerPrimary.id, volunteerBackup.id, family.id],
    clusters: [clusterA.id, clusterB.id],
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
