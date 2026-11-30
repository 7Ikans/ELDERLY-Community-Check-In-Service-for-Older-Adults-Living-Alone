import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

class _NoPhotoOption {
  const _NoPhotoOption({
    required this.keyName,
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isDangerAccent = false,
  });

  final String keyName;
  final String value;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDangerAccent;
}

class NoPhotoReportPage extends StatefulWidget {
  const NoPhotoReportPage({
    super.key,
    required this.elderName,
    this.initialNotes,
  });

  final String elderName;
  final String? initialNotes;

  @override
  State<NoPhotoReportPage> createState() => _NoPhotoReportPageState();
}

class _NoPhotoReportPageState extends State<NoPhotoReportPage> {
  int _selectedIndex = 0;
  late final TextEditingController _notesCtrl;

  static const _options = <_NoPhotoOption>[
    _NoPhotoOption(
      keyName: 'reason-resting-option',
      value: 'Lansia sedang beristirahat',
      title: 'Lansia Sedang Tidur / Istirahat',
      subtitle: 'Terlihat bernapas tenang dari ruang tamu',
      icon: Icons.bedtime_outlined,
    ),
    _NoPhotoOption(
      keyName: 'reason-uncomfortable-option',
      value: 'Tidak nyaman difoto',
      title: 'Lansia Tidak Nyaman Difoto',
      subtitle: 'Menghormati keinginan lansia saat kunjungan',
      icon: Icons.privacy_tip_outlined,
      isDangerAccent: true,
    ),
    _NoPhotoOption(
      keyName: 'reason-bathing-option',
      value: 'Sedang mandi / ganti pakaian',
      title: 'Sedang Mandi / Ganti Pakaian',
      subtitle: 'Menjaga privasi ruang pribadi lansia',
      icon: Icons.shower_outlined,
    ),
    _NoPhotoOption(
      keyName: 'reason-camera-issue-option',
      value: 'Kamera HP relawan bermasalah',
      title: 'Kamera HP Relawan Bermasalah',
      subtitle: 'Kamera gagal memuat gambar sementara',
      icon: Icons.no_photography_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _notesCtrl = TextEditingController(text: widget.initialNotes ?? '');
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submitSelected() {
    final chosen = _options[_selectedIndex];
    Navigator.of(context).pop(<String, String>{
      'reason': chosen.value,
      'notes': _notesCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  _CircleBackButton(onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Laporan Tanpa Foto',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                children: [
                  Text(
                    'Pilih alasan singkat demi menjaga privasi ${widget.elderName}',
                    style: const TextStyle(
                      color: AppColors.slateMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < _options.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final opt = _options[i];
                        final selected = i == _selectedIndex;
                        final borderColor = selected
                            ? (opt.isDangerAccent
                                ? AppColors.statusMerah
                                : AppColors.emeraldPrimary)
                            : (opt.isDangerAccent
                                ? AppColors.redBorder
                                : AppColors.borderSubtle);
                        final bgColor = selected
                            ? (opt.isDangerAccent
                                ? AppColors.redSoft
                                : AppColors.emeraldSoft)
                            : (opt.isDangerAccent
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
                            key: Key(opt.keyName),
                            onTap: () {
                              if (selected) {
                                _submitSelected();
                              } else {
                                setState(() => _selectedIndex = i);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: selected
                                          ? (opt.isDangerAccent
                                              ? AppColors.statusMerah
                                              : AppColors.emeraldPrimary)
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: selected
                                            ? Colors.transparent
                                            : (opt.isDangerAccent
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              opt.icon,
                                              size: 16,
                                              color: opt.isDangerAccent
                                                  ? AppColors.redText
                                                  : AppColors.navyDark,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                opt.title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          opt.subtitle,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: selected &&
                                                    !opt.isDangerAccent
                                                ? AppColors.emeraldDark
                                                : AppColors.slateMuted,
                                            fontWeight: FontWeight.w500,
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
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 2),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Singkat (Opsional)',
                      hintText:
                          'Contoh: Sedang tidur siang, napas teratur.',
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                border: const Border(
                  top: BorderSide(color: AppColors.borderSubtle),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navyDark.withValues(alpha: 0.05),
                    blurRadius: 14,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitSelected,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyDark,
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Kirim Check-In Tanpa Foto'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleBackButton extends StatelessWidget {
  const _CircleBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: const Icon(
          Icons.chevron_left_rounded,
          color: AppColors.navyDark,
          size: 22,
        ),
      ),
    );
  }
}
