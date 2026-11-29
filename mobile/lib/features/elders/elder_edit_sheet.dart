import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import '../roster/roster_models.dart';
import '../roster/roster_provider.dart';
import 'elder_repository.dart';

Future<void> showEditElderSheet(
  BuildContext context,
  WidgetRef ref,
  ElderSummary elder,
) async {
  final savedMsg = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.cardSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _EditElderSheetBody(elder: elder),
  );

  if (savedMsg != null && context.mounted) {
    ref.invalidate(eldersFutureProvider);
    ref.invalidate(rosterDashboardProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(savedMsg),
        backgroundColor: AppColors.emeraldDark,
      ),
    );
  }
}

class _EditElderSheetBody extends ConsumerStatefulWidget {
  const _EditElderSheetBody({required this.elder});

  final ElderSummary elder;

  @override
  ConsumerState<_EditElderSheetBody> createState() =>
      _EditElderSheetBodyState();
}

class _EditElderSheetBodyState extends ConsumerState<_EditElderSheetBody> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _houseCtrl;
  late final TextEditingController _medicalCtrl;
  late final TextEditingController _notesCtrl;
  String? _clusterId;
  String? _clusterName;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.elder.name);
    _ageCtrl = TextEditingController(text: widget.elder.age.toString());
    _addressCtrl = TextEditingController(text: widget.elder.address);
    _houseCtrl = TextEditingController(text: widget.elder.houseNumber);
    _medicalCtrl =
        TextEditingController(text: widget.elder.medicalHistory ?? '');
    _notesCtrl = TextEditingController(text: widget.elder.notes ?? '');
    _clusterId = widget.elder.microClusterId;
    _clusterName = widget.elder.microCluster;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _addressCtrl.dispose();
    _houseCtrl.dispose();
    _medicalCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final age = int.tryParse(_ageCtrl.text.trim());
    if (_nameCtrl.text.trim().isEmpty ||
        _addressCtrl.text.trim().isEmpty ||
        age == null ||
        age < 1 ||
        age > 130) {
      setState(() => _error = 'Nama, usia valid, dan alamat wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(elderRepositoryProvider).updateElder(
            elderId: widget.elder.id,
            name: _nameCtrl.text.trim(),
            age: age,
            address: _addressCtrl.text.trim(),
            houseNumber: _houseCtrl.text.trim(),
            medicalHistory: _medicalCtrl.text.trim(),
            notes: _notesCtrl.text.trim(),
            microClusterId: _clusterId,
            microCluster: _clusterName,
          );
      if (mounted) {
        Navigator.of(context).pop('Profil ${widget.elder.name} diperbarui.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rosterAsync = ref.watch(rosterDashboardProvider);
    final clusters = rosterAsync.maybeWhen(
      data: (d) => d.rosters,
      orElse: () => const <DutyRosterItem>[],
    );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ubah Profil Lansia',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Lengkap'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Usia'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _houseCtrl,
                    decoration: const InputDecoration(labelText: 'No. Rumah'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _addressCtrl,
              decoration: const InputDecoration(labelText: 'Alamat'),
            ),
            const SizedBox(height: 10),
            if (clusters.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                initialValue:
                    clusters.any((c) => c.microCluster.id == _clusterId)
                        ? _clusterId
                        : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Mikro-Klaster'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Belum ditentukan'),
                  ),
                  for (final r in clusters)
                    DropdownMenuItem<String?>(
                      value: r.microCluster.id,
                      child: Text(
                        '${r.microCluster.name} (${r.microCluster.elders.length}/3 Rumah)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  setState(() {
                    _clusterId = val;
                    _clusterName = val == null
                        ? 'Belum Ditentukan'
                        : clusters
                            .firstWhere((c) => c.microCluster.id == val)
                            .microCluster
                            .name;
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _medicalCtrl,
              decoration: const InputDecoration(
                labelText: 'Riwayat Penyakit Penyerta',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan Kunjungan',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.redText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
              child: Text(_saving ? 'Menyimpan...' : 'Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}
