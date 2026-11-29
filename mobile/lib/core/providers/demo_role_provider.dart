import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/demo_role.dart';

class DemoRoleNotifier extends Notifier<DemoSession?> {
  @override
  DemoSession? build() => null;

  void selectRole(UserRole role) {
    state = DemoSession.fromRole(role);
    ref.read(activeTabIndexProvider.notifier).reset();
  }

  void clearRole() {
    state = null;
    ref.read(activeTabIndexProvider.notifier).reset();
  }
}

class ActiveTabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) {
    state = index;
  }

  void reset() {
    state = 0;
  }
}

final demoRoleProvider = NotifierProvider<DemoRoleNotifier, DemoSession?>(
  DemoRoleNotifier.new,
);

final activeTabIndexProvider = NotifierProvider<ActiveTabIndexNotifier, int>(
  ActiveTabIndexNotifier.new,
);
