import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/providers/demo_role_provider.dart';
import '../../core/theme/theme.dart';

Future<void> showRoleSwitcherSheet(BuildContext context, WidgetRef ref) {
  final currentRole = ref.read(demoRoleProvider)?.role;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.cardSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ganti Peran Demo',
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Berpindah peran secara instan untuk demo RBAC & data minimization.',
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 16),
              for (final role in UserRole.values) ...[
                Builder(
                  builder: (context) {
                    final isSelected = currentRole == role;
                    final accent = role == UserRole.adminRt
                        ? AppColors.navyDark
                        : role == UserRole.volunteer
                            ? AppColors.emeraldPrimary
                            : AppColors.skyBlue;
                    final softBg = role == UserRole.adminRt
                        ? const Color(0xFFE8EDF5)
                        : role == UserRole.volunteer
                            ? AppColors.emeraldSoft
                            : AppColors.infoSoft;

                    return Material(
                      color: isSelected
                          ? AppColors.emeraldSoft
                          : AppColors.cardSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.emeraldPrimary
                              : AppColors.borderSubtle,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('sheet-role-${role.apiValue}'),
                        onTap: () {
                          ref.read(demoRoleProvider.notifier).selectRole(role);
                          Navigator.of(sheetContext).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: softBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  role == UserRole.adminRt
                                      ? Icons.shield_outlined
                                      : role == UserRole.volunteer
                                          ? Icons.volunteer_activism_outlined
                                          : Icons.favorite_outline_rounded,
                                  color: accent,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          role.label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: softBg,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            role.apiValue,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: accent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      role.defaultDisplayName,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.slateMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.emeraldPrimary,
                                  size: 20,
                                )
                              else
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.slate400,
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
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  ref.read(demoRoleProvider.notifier).clearRole();
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Kembali ke Layar Pilih Peran'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
