import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/demo_role_provider.dart';
import 'core/theme/theme.dart';
import 'features/navigation/main_shell_screen.dart';
import 'features/role_switcher/role_switcher_screen.dart';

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
      title: 'Elderly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: activeSession == null
          ? const RoleSwitcherScreen()
          : const MainShellScreen(),
    );
  }
}
