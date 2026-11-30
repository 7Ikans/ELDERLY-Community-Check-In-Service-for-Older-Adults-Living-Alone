import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/demo_role_provider.dart';
import 'core/theme/theme.dart';
import 'features/navigation/main_shell_screen.dart';
import 'features/role_switcher/role_switcher_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(
    const ProviderScope(
      child: ElderlyApp(),
    ),
  );
}

class ElderlyApp extends ConsumerWidget {
  const ElderlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeSession = ref.watch(demoRoleProvider);

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Elderly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            // Pada browser desktop lebar, tampilkan bingkai mobile 420px terpusat agar proporsional seperti referensi mobile
            if (constraints.maxWidth > 520) {
              return ColoredBox(
                color: AppColors.canvasBackdrop,
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceBackground,
                      border: const Border.symmetric(
                        vertical: BorderSide(color: AppColors.borderSubtle),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navyDark.withValues(alpha: 0.12),
                          blurRadius: 36,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
                ),
              );
            }
            return child;
          },
        );
      },
      home: activeSession == null
          ? const RoleSwitcherScreen()
          : const MainShellScreen(),
    );
  }
}
