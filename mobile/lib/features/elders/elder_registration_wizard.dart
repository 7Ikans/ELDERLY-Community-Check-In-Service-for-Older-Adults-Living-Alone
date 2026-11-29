import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../roster/roster_models.dart';
import '../roster/roster_provider.dart';
import 'device_pairing_screen.dart';
import 'elder_repository.dart';

class ElderRegistrationWizardScreen extends ConsumerStatefulWidget {
  const ElderRegistrationWizardScreen({super.key});

  @override
  ConsumerState<ElderRegistrationWizardScreen> createState() =>
      _ElderRegistrationWizardScreenState();
}

class _ElderRegistrationWizardScreenState
    extends ConsumerState<ElderRegistrationWizardScreen> {
  // 0: Profil Lansia, 1: Persetujuan & Privasi, 2: Pairing Gelang, 3: Koneksi WiFi BLE, 4: Selesai
  int _stepIndex = 0;

  // Step 1 controllers
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _houseNumberCtrl = TextEditingController();
  final _medicalCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final Set<String> _selectedConditions = <String>{};
  String? _selectedClusterId;
  String? _selectedClusterName;
  String? _step1Error;

  // Step 2 explicit consent
  bool _explicitConsent = false;
  bool _savingElder = false;
  String? _step2Error;

  // Created elder & paired device state
  ElderSummary? _createdElder;
  String? _pairedDeviceId;
  bool _isContingencyMode = false;

  // Step 4 WiFi provisioning
  final _ssidCtrl = TextEditingController(text: 'WiFi_Rumah_2.4G');
  final _wifiPassCtrl = TextEditingController();
  bool _activating247 = false;
  String? _step4Error;

  static const _conditionPresets = <String>[
    'DARAH TINGGI',
    'RISIKO JATUH',
    'DIABETES',
    'ASMA',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _addressCtrl.dispose();
    _houseNumberCtrl.dispose();
    _medicalCtrl.dispose();
    _notesCtrl.dispose();
    _ssidCtrl.dispose();
    _wifiPassCtrl.dispose();
    super.dispose();
  }

  String? _buildMedicalHistoryPayload() {
    final parts = <String>[];
    if (_selectedConditions.isNotEmpty) {
      parts.add('Catatan kondisi: ${_selectedConditions.join(', ')}');
    }
    if (_medicalCtrl.text.trim().isNotEmpty) {
      parts.add(_medicalCtrl.text.trim());
    }
    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }

  void _goToConsentStep() {
    final name = _nameCtrl.text.trim();
    final age = int.tryParse(_ageCtrl.text.trim());
    final address = _addressCtrl.text.trim();

    if (name.isEmpty || address.isEmpty || age == null || age < 1 || age > 130) {
      setState(() {
        _step1Error =
            'Lengkapi nama lengkap, usia valid (1–130 tahun), dan alamat rumah.';
      });
      return;
    }

    setState(() {
      _step1Error = null;
      _stepIndex = 1;
    });
  }

  Future<void> _submitConsentAndCreateElder() async {
    if (!_explicitConsent) {
      setState(() {
        _step2Error =
            'Persetujuan eksplisit (Explicit Consent) wajib dicentang terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _savingElder = true;
      _step2Error = null;
    });

    try {
      final elder = await ref.read(elderRepositoryProvider).createElder(
            name: _nameCtrl.text.trim(),
            age: int.parse(_ageCtrl.text.trim()),
            address: _addressCtrl.text.trim(),
            houseNumber: _houseNumberCtrl.text.trim().isEmpty
                ? '-'
                : _houseNumberCtrl.text.trim(),
            medicalHistory: _buildMedicalHistoryPayload(),
            notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
            microClusterId: _selectedClusterId,
            microCluster: _selectedClusterName,
            explicitConsent: true,
          );

      ref.invalidate(eldersFutureProvider);
      ref.invalidate(rosterDashboardProvider);

      if (!mounted) return;
      setState(() {
        _createdElder = elder;
        _savingElder = false;
        _stepIndex = 2;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _savingElder = false;
        _step2Error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _activate247Wifi() async {
    if (_createdElder == null || _pairedDeviceId == null) return;
    if (_ssidCtrl.text.trim().isEmpty) {
      setState(() {
        _step4Error = 'Masukkan nama SSID WiFi rumah (2.4 GHz).';
      });
      return;
    }

    setState(() {
      _activating247 = true;
      _step4Error = null;
    });

    try {
      await ref.read(elderRepositoryProvider).pairDevice(
            elderId: _createdElder!.id,
            deviceId: _pairedDeviceId!,
            wifiProvisioned: true,
          );
      ref.invalidate(eldersFutureProvider);
      if (!mounted) return;
      setState(() {
        _activating247 = false;
        _stepIndex = 4;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _activating247 = false;
        _step4Error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (_stepIndex < 4)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton.outlined(
                          onPressed: _savingElder || _activating247
                              ? null
                              : () {
                                  if (_stepIndex == 0 || _createdElder != null && _stepIndex == 2) {
                                    Navigator.of(context).pop();
                                  } else {
                                    setState(() => _stepIndex -= 1);
                                  }
                                },
                          style: IconButton.styleFrom(
                            side: const BorderSide(color: AppColors.borderSubtle),
                          ),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          'Langkah ${_stepIndex + 1} dari 4',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (int i = 0; i < 4; i++) ...[
                          Expanded(
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: i <= _stepIndex
                                    ? AppColors.emeraldPrimary
                                    : AppColors.borderSubtle,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          if (i < 3) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: _buildCurrentStep(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_stepIndex) {
      case 0:
        return _buildStep1Profile(context);
      case 1:
        return _buildStep2Consent(context);
      case 2:
        return _buildStep3Pairing(context);
      case 3:
        return _buildStep4WifiProvisioning(context);
      default:
        return _buildStep5Done(context);
    }
  }

  Widget _buildStep1Profile(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rosterAsync = ref.watch(rosterDashboardProvider);
    final clusters = rosterAsync.maybeWhen(
      data: (d) => d.rosters,
      orElse: () => const <DutyRosterItem>[],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.emeraldBorder),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.emeraldPrimary,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PENDAFTARAN WARGA LANSIA',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.emeraldPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Profil Lansia',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Nama Panggilan & Lengkap',
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('elder-name-field'),
          controller: _nameCtrl,
          decoration: const InputDecoration(
            hintText: 'Contoh: Pak Budi Santoso',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Usia (thn)',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('elder-age-field'),
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '68'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nomor Rumah / Blok',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('elder-house-field'),
                    controller: _houseNumberCtrl,
                    decoration: const InputDecoration(hintText: 'Blok B14'),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Alamat Lengkap',
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('elder-address-field'),
          controller: _addressCtrl,
          decoration: const InputDecoration(
            hintText: 'Contoh: Jl. Melati No. 14, RT 01',
          ),
        ),
        const SizedBox(height: 12),
        if (clusters.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.emeraldBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                key: const Key('elder-cluster-dropdown'),
                value: _selectedClusterId,
                isExpanded: true,
                hint: const Text(
                  'Pilih Mikro-Klaster Relawan (Opsional)',
                  style: TextStyle(
                    color: AppColors.emeraldDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Belum ditentukan'),
                  ),
                  for (final r in clusters)
                    DropdownMenuItem<String?>(
                      value: r.microCluster.id,
                      child: Text(
                        '${r.microCluster.name} (${r.primaryVolunteer.name}) • ${r.microCluster.elders.length}/3 Rumah',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedClusterId = val;
                    _selectedClusterName = val == null
                        ? null
                        : clusters
                            .firstWhere((r) => r.microCluster.id == val)
                            .microCluster
                            .name;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          'Riwayat Penyakit Penyerta (Opsional — Rahasia)',
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final chip in _conditionPresets)
              FilterChip(
                selected: _selectedConditions.contains(chip),
                selectedColor: AppColors.navyDark,
                checkmarkColor: Colors.white,
                label: Text(
                  chip,
                  style: TextStyle(
                    color: _selectedConditions.contains(chip)
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedConditions.add(chip);
                    } else {
                      _selectedConditions.remove(chip);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('elder-medical-field'),
          controller: _medicalCtrl,
          decoration: const InputDecoration(
            hintText: 'Tambahan catatan kondisi (mis. rutin kontrol)',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Petunjuk Akses / Catatan Kunjungan',
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('elder-notes-field'),
          controller: _notesCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Contoh: Ketuk pintu samping lebih keras',
          ),
        ),
        if (_step1Error != null) ...[
          const SizedBox(height: 12),
          Text(
            _step1Error!,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.redText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('wizard-next-to-consent'),
          onPressed: _goToConsentStep,
          style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
          child: const Text('Lanjut ke Persetujuan →'),
        ),
      ],
    );
  }

  Widget _buildStep2Consent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.emeraldSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: AppColors.emeraldPrimary,
              size: 34,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Persetujuan & Privasi',
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        const _PrivacyFeatureCard(
          icon: Icons.lock_outline_rounded,
          iconBg: AppColors.skyBlueSoft,
          iconColor: AppColors.skyBlue,
          title: 'Data Minimal & Terenkripsi',
          subtitle: 'Persetujuan dapat ditarik & data dapat dihapus kapan saja.',
        ),
        const SizedBox(height: 10),
        const _PrivacyFeatureCard(
          icon: Icons.person_outline_rounded,
          iconBg: AppColors.emeraldSoft,
          iconColor: AppColors.emeraldPrimary,
          title: 'Privasi Lingkungan RT Terjaga',
          subtitle:
              'Relawan hanya melihat status aman/perlu cek tanpa riwayat penyakit.',
        ),
        const SizedBox(height: 10),
        const _PrivacyFeatureCard(
          icon: Icons.monitor_heart_outlined,
          iconBg: AppColors.amberSoft,
          iconColor: AppColors.amberText,
          title: 'Bukan Alat Diagnosis Medis',
          subtitle:
              'Peringatan dini komunitas bersifat indikatif, bukan pengganti dokter.',
        ),
        const SizedBox(height: 14),
        Card(
          color: AppColors.emeraldSoft,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.emeraldBorder, width: 1.4),
          ),
          child: CheckboxListTile(
            key: const Key('explicit-consent-checkbox'),
            value: _explicitConsent,
            activeColor: AppColors.navyDark,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'Lansia atau wali menyetujui pemantauan gelang 24/7 serta foto kunjungan relawan (auto-hapus 7/30 hari).',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
            onChanged: (val) {
              setState(() {
                _explicitConsent = val ?? false;
                if (_explicitConsent) _step2Error = null;
              });
            },
          ),
        ),
        if (!_explicitConsent) ...[
          const SizedBox(height: 10),
          Text(
            'Centang kotak persetujuan eksplisit di atas untuk mengaktifkan tombol simpan profil.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.amberText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (_step2Error != null) ...[
          const SizedBox(height: 10),
          Text(
            _step2Error!,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.redText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          key: const Key('consent-submit-button'),
          onPressed: (_explicitConsent && !_savingElder)
              ? _submitConsentAndCreateElder
              : null,
          style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
          child: _savingElder
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Setuju & Lanjutkan →'),
        ),
      ],
    );
  }

  Widget _buildStep3Pairing(BuildContext context) {
    final elder = _createdElder!;
    return DevicePairingBody(
      elderId: elder.id,
      elderName: elder.name,
      isPaired: false,
      onPairedSuccess: (deviceId, message) {
        ref.invalidate(eldersFutureProvider);
        setState(() {
          _pairedDeviceId = deviceId;
          _isContingencyMode = false;
          _stepIndex = 3;
        });
      },
      onContingencySelected: () async {
        await ref.read(elderRepositoryProvider).updateElder(
              elderId: elder.id,
              name: elder.name,
              age: elder.age,
              address: elder.address,
              houseNumber: elder.houseNumber,
              medicalHistory: elder.medicalHistory,
              notes: elder.notes,
              microClusterId: elder.microClusterId,
              microCluster: elder.microCluster,
              monitoringMode: 'CONTINGENCY_VISIT_ONLY',
            );
        ref.invalidate(eldersFutureProvider);
        if (!mounted) return;
        setState(() {
          _isContingencyMode = true;
          _stepIndex = 4;
        });
      },
    );
  }

  Widget _buildStep4WifiProvisioning(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Koneksi WiFi Gelang',
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.skyBlueSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.skyBlueBorder),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.skyBlue,
                child: Icon(Icons.bluetooth_connected, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(
                '${_pairedDeviceId ?? "BAND"} Terhubung BLE',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kirim kredensial WiFi rumah lansia ke gelang pintar',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.skyBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JARINGAN WIFI RUMAH (2.4 GHz)',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ssidCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama SSID WiFi',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _wifiPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata Sandi WiFi',
                    hintText: '••••••••',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '✓ Jam lokal RTC DS3231 otomatis disinkronkan via NTP',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.emeraldDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (_step4Error != null) ...[
          const SizedBox(height: 10),
          Text(
            _step4Error!,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.redText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('activate-247-button'),
          onPressed: _activating247 ? null : _activate247Wifi,
          child: _activating247
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('✓ Aktifkan Penjagaan 24/7'),
        ),
      ],
    );
  }

  Widget _buildStep5Done(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final elder = _createdElder!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _isContingencyMode
                  ? '✓ PENDAFTARAN SELESAI — MODE KUNJUNGAN SAJA'
                  : '✓ PENDAFTARAN SELESAI — AKTIF 24/7',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.emeraldDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: AppColors.emeraldSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: AppColors.statusHijau,
              size: 54,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _isContingencyMode
              ? 'Profil Lansia Terdaftar!'
              : 'Penjagaan 24/7 Aktif!',
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${elder.name} • ${elder.address}',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.emeraldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _isContingencyMode
                      ? '✓ Mode Kontingensi (Kunjungan Relawan)'
                      : '✓ ${_pairedDeviceId ?? "BAND"} Terhubung WiFi Rumah',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.emeraldDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Persetujuan eksplisit tercatat. Nilai acuan awal (Baseline 7 hari: SpO2 ≥ 95%, BPM 60–100, Suhu 32–35°C) telah diaktifkan.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('wizard-finish-button'),
          onPressed: () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
          child: const Text('✓ Selesai & Kembali ke Beranda RT'),
        ),
      ],
    );
  }
}

class _PrivacyFeatureCard extends StatelessWidget {
  const _PrivacyFeatureCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
