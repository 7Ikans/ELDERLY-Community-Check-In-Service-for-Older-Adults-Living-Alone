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
                ListTile(
                  key: Key('sheet-role-${role.apiValue}'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: currentRole == role
                          ? AppColors.emeraldPrimary
                          : AppColors.borderSubtle,
                      width: currentRole == role ? 1.5 : 1,
                    ),
                  ),
                  tileColor: currentRole == role
                      ? AppColors.emeraldSoft
                      : AppColors.cardSurface,
                  leading: Icon(
                    role == UserRole.adminRt
                        ? Icons.account_balance_outlined
                        : role == UserRole.volunteer
                            ? Icons.volunteer_activism_outlined
                            : Icons.family_restroom_outlined,
                    color: AppColors.emeraldPrimary,
                  ),
                  title: Text(
                    role.label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${role.defaultDisplayName} (${role.apiValue})'),
                  trailing: currentRole == role
                      ? const Icon(
                          Icons.check_circle,
                          color: AppColors.emeraldPrimary,
                        )
                      : null,
                  onTap: () {
                    ref.read(demoRoleProvider.notifier).selectRole(role);
                    Navigator.of(sheetContext).pop();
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
