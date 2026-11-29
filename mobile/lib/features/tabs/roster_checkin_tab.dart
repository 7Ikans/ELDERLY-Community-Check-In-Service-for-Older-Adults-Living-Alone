import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/demo_role.dart';
import '../../core/providers/demo_role_provider.dart';
import '../roster/admin_roster_view.dart';
import '../roster/volunteer_roster_view.dart';

class RosterCheckinTab extends ConsumerWidget {
  const RosterCheckinTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(demoRoleProvider);
    if (session == null) {
      return const SizedBox.shrink();
    }

    if (session.role == UserRole.adminRt) {
      return const AdminRosterView();
    }

    if (session.role == UserRole.volunteer) {
      return const VolunteerRosterView();
    }

    return const SizedBox.shrink();
  }
}
