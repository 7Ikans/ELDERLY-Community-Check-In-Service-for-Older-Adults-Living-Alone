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

  static const _outcomes = <({String code, String label, String desc})>[
    (
      code: 'AMAN',
      label: 'Aman (Lansia Baik)',
      desc: 'Kondisi terpantau stabil setelah dicek langsung.',
    ),
    (
      code: 'BUTUH_BANTUAN_MEDIS',
      label: 'Butuh Bantuan Medis',
      desc: 'Disarankan rujukan tenaga medis / puskesmas / 112.',
    ),
    (
      code: 'TIDAK_DI_RUMAH',
      label: 'Tidak Di Rumah',
      desc: 'Lansia sedang pergi / bersama keluarga.',
    ),
    (
      code: 'ALARM_PALSU',
      label: 'Alarm Palsu',
      desc: 'Gelang terbentur atau dilepas tanpa kejadian jatuh.',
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
              'Penutupan Kasus (Resolve)',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.alert.elder.name} • ${widget.alert.title}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Hasil Kunjungan (Wajib)',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final item in _outcomes) ...[
              Card(
                clipBehavior: Clip.antiAlias,
                color: _selectedOutcome == item.code
                    ? AppColors.emeraldSoft
                    : AppColors.cardSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: _selectedOutcome == item.code
                        ? AppColors.emeraldPrimary
                        : AppColors.borderSubtle,
                  ),
                ),
                child: InkWell(
                  key: Key('resolve-outcome-${item.code}'),
                  onTap: _saving
                      ? null
                      : () => setState(() => _selectedOutcome = item.code),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _selectedOutcome == item.code
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: _selectedOutcome == item.code
                              ? AppColors.emeraldPrimary
                              : AppColors.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.label,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                item.desc,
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
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 6),
            TextField(
              key: const Key('resolve-notes-field'),
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Singkat Hasil Pengecekan',
                hintText: 'Contoh: Lansia dalam keadaan baik di ruang tamu.',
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
              style: FilledButton.styleFrom(backgroundColor: AppColors.navyDark),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                _saving ? 'Menyimpan...' : 'Tutup Kasus (Selesai)',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
