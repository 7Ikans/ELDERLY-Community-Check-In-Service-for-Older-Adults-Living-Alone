import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

class RoleSwitcherScreen extends ConsumerWidget {
  const RoleSwitcherScreen({super.key});

  IconData _iconForRole(UserRole role) {
    switch (role) {
      case UserRole.adminRt:
        return Icons.shield_outlined;
      case UserRole.volunteer:
        return Icons.volunteer_activism_outlined;
      case UserRole.family:
        return Icons.favorite_outline_rounded;
    }
  }

  Color _accentForRole(UserRole role) {
    switch (role) {
      case UserRole.adminRt:
        return AppColors.navyDark;
      case UserRole.volunteer:
        return AppColors.emeraldPrimary;
      case UserRole.family:
        return AppColors.skyBlue;
    }
  }

  Color _softBgForRole(UserRole role) {
    switch (role) {
      case UserRole.adminRt:
        return const Color(0xFFE8EDF5);
      case UserRole.volunteer:
        return AppColors.emeraldSoft;
      case UserRole.family:
        return AppColors.infoSoft;
    }
  }

  String _tabSummaryForRole(UserRole role) {
    switch (role) {
      case UserRole.adminRt:
        return '5 Tab • Pantau Seluruh RT';
      case UserRole.volunteer:
        return '5 Tab • Data Minimization Aktif';
      case UserRole.family:
        return '4 Tab • Tanpa Piket & Kunjungan';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.surfaceBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero Dark Navy ala Splash Prototype — langsung lanjut pilih peran tanpa login
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF111C33),
                      AppColors.navyDark,
                      Color(0xFF0B1220),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navyDark.withValues(alpha: 0.24),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -46,
                      top: -54,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.statusHijau.withValues(alpha: 0.28),
                              AppColors.statusHijau.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF10B981),
                                      AppColors.emeraldPrimary,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.statusHijau
                                          .withValues(alpha: 0.45),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.monitor_heart_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Elderly',
                                      style: textTheme.headlineMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.8,
                                        height: 1.05,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.09),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.14),
                                        ),
                                      ),
                                      child: const Text(
                                        'MODE DEMO INSTAN · TANPA LOGIN',
                                        style: TextStyle(
                                          color: Color(0xFF6EE7B7),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Penjagaan lansia berbasis komunitas RT, dengan smartband yang bekerja 24/7 tanpa perlu HP lansia.',
                            style: TextStyle(
                              color: Color(0xFFA7B4C8),
                              fontSize: 12.5,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const _SplashBenefitRow(
                            icon: Icons.groups_outlined,
                            title: 'Mikro-klaster relawan RT',
                            subtitle:
                                '2–3 rumah terdekat per relawan, dengan cadangan.',
                          ),
                          const SizedBox(height: 10),
                          const _SplashBenefitRow(
                            icon: Icons.watch_outlined,
                            title: 'Smartband 24/7 tanpa HP lansia',
                            subtitle:
                                'Pantau denyut, SpO₂, suhu kulit, dan kemungkinan jatuh.',
                          ),
                          const SizedBox(height: 10),
                          const _SplashBenefitRow(
                            icon: Icons.verified_user_outlined,
                            title: 'Bukti kunjungan live camera',
                            subtitle:
                                'Tanpa galeri demi martabat lansia & terenkripsi.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.emeraldBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.emeraldDark,
                      size: 17,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Bukan alat diagnosis medis · Sistem peringatan dini komunitas untuk mempercepat respons warga.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.emeraldDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          height: 1.38,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Pilih Peran Demo',
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Tanpa login — pilih peran untuk langsung menguji RBAC & alur kerja. Header HTTP dikirim otomatis ke backend.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.slateMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              for (final role in UserRole.values) ...[
                _RoleCardButton(
                  key: Key('role-button-${role.apiValue}'),
                  role: role,
                  icon: _iconForRole(role),
                  accentColor: _accentForRole(role),
                  softBgColor: _softBgForRole(role),
                  tabSummary: _tabSummaryForRole(role),
                  onPressed: () {
                    ref.read(demoRoleProvider.notifier).selectRole(role);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashBenefitRow extends StatelessWidget {
  const _SplashBenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFF34D399).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFF34D399).withValues(alpha: 0.25),
            ),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF6EE7B7),
            size: 16,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFE2E8F0),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF8494AB),
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoleCardButton extends StatelessWidget {
  const _RoleCardButton({
    super.key,
    required this.role,
    required this.icon,
    required this.accentColor,
    required this.softBgColor,
    required this.tabSummary,
    required this.onPressed,
  });

  final UserRole role;
  final IconData icon;
  final Color accentColor;
  final Color softBgColor;
  final String tabSummary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: softBgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: accentColor, size: 23),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          role.label,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: softBgColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            role.apiValue,
                            style: textTheme.labelSmall?.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      role.defaultDisplayName,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.emeraldDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role.roleDescription,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.slateMuted,
                        fontSize: 12,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceBackground,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        tabSummary,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.navyDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppColors.slate400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
