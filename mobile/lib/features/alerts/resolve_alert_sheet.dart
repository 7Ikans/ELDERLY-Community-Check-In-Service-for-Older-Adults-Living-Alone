import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import 'alerts_provider.dart';
import 'dispatch_provider.dart';

Future<AlertItem?> showResolveAlertSheet(
  BuildContext context,
  WidgetRef ref,
  AlertItem alert,
) async {
  final resolved = await showModalBottomSheet<AlertItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.cardSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ResolveAlertSheetBody(alert: alert),
  );

  if (resolved != null && context.mounted) {
    ref.read(dispatchProvider.notifier).updateState(DispatchState.resolved);
    ref.invalidate(alertsFutureProvider);
    ref.invalidate(eldersFutureProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kasus berhasil ditutup.'),
        backgroundColor: AppColors.emeraldDark,
      ),
    );
  }
  return resolved;
}

class _ResolveAlertSheetBody extends ConsumerStatefulWidget {
  const _ResolveAlertSheetBody({required this.alert});

  final AlertItem alert;

  @override
  ConsumerState<_ResolveAlertSheetBody> createState() =>
      _ResolveAlertSheetBodyState();
}

class _ResolveAlertSheetBodyState
    extends ConsumerState<_ResolveAlertSheetBody> {
  String _selectedOutcome = 'AMAN';
  final TextEditingController _notesCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  static const _outcomes = <({
    String code,
    String label,
    String desc,
    bool isMedical,
  })>[
    (
      code: 'AMAN',
      label: 'Aman',
      desc: 'Lansia selamat & kondisi terkendali.',
      isMedical: false,
    ),
    (
      code: 'BUTUH_BANTUAN_MEDIS',
      label: 'Butuh Bantuan Medis',
      desc: 'Rujuk Puskesmas / panggil ambulans 112.',
      isMedical: true,
    ),
    (
      code: 'TIDAK_DI_RUMAH',
      label: 'Tidak di Rumah',
      desc: 'Sedang keluar bersama keluarga / tetangga.',
      isMedical: false,
    ),
    (
      code: 'ALARM_PALSU',
      label: 'Alarm Palsu',
      desc: 'Gelang terjatuh atau terbentur tanpa insiden.',
      isMedical: false,
    ),
  ];

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final resolved = await ref.read(alertsRepositoryProvider).resolveAlert(
            widget.alert.id,
            outcome: _selectedOutcome,
            notes: _notesCtrl.text.trim(),
          );
      if (mounted) {
        Navigator.of(context).pop(resolved);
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
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tutup Kasus Darurat',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.alert.elder.name} — ${widget.alert.title}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.slateMuted,
              ),
            ),
            const SizedBox(height: 16),
            for (final item in _outcomes) ...[
              Builder(
                builder: (context) {
                  final selected = _selectedOutcome == item.code;
                  final borderColor = selected
                      ? (item.isMedical
                          ? AppColors.statusMerah
                          : AppColors.emeraldPrimary)
                      : (item.isMedical
                          ? AppColors.redBorder
                          : AppColors.borderSubtle);
                  final bgColor = selected
                      ? (item.isMedical
                          ? AppColors.redSoft
                          : AppColors.emeraldSoft)
                      : (item.isMedical
                          ? const Color(0xFFFFF8F8)
                          : AppColors.cardSurface);

                  return Material(
                    color: bgColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: borderColor,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: Key('resolve-outcome-${item.code}'),
                      onTap: _saving
                          ? null
                          : () =>
                              setState(() => _selectedOutcome = item.code),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? (item.isMedical
                                        ? AppColors.statusMerah
                                        : AppColors.emeraldPrimary)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: selected
                                      ? Colors.transparent
                                      : (item.isMedical
                                          ? AppColors.statusMerah
                                          : AppColors.borderStrong),
                                  width: 1.8,
                                ),
                              ),
                              child: selected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.label,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    item.desc,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: item.isMedical
                                          ? AppColors.redText
                                          : selected
                                              ? AppColors.emeraldDark
                                              : AppColors.slateMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            TextField(
              key: const Key('resolve-notes-field'),
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Singkat Hasil Pengecekan',
                hintText: 'Contoh: Terpeleset ringan, sudah duduk tenang.',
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
            FilledButton.icon(
              key: const Key('confirm-resolve-alert-button'),
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navyDark,
                minimumSize: const Size(double.infinity, 52),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(
                _saving ? 'Menyimpan...' : 'Simpan & Tutup Kasus',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
