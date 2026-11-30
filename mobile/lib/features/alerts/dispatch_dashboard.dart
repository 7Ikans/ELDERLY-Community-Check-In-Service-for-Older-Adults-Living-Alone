import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:elderly_mobile/features/alerts/dispatch_provider.dart';

class FamilyDispatchDashboard extends ConsumerWidget {
  final String alertId;
  const FamilyDispatchDashboard({super.key, required this.alertId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dispatchProvider);
    
    return Scaffold(
      appBar: AppBar(title: const Text('Status Penanganan Darurat')),
      body: Center(
        child: Column(
          children: [
            const SizedBox(height: 50),
            _buildStateIcon(state),
            const SizedBox(height: 20),
            Text(_getStateText(state), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildStateIcon(DispatchState state) {
    switch (state) {
      case DispatchState.SEARCHING: return const CircularProgressIndicator();
      case DispatchState.CLAIMED: return const Icon(Icons.directions_run, size: 100, color: Colors.amber);
      case DispatchState.RESOLVED: return const Icon(Icons.check_circle, size: 100, color: Colors.green);
    }
  }

  String _getStateText(DispatchState state) {
    switch (state) {
      case DispatchState.SEARCHING: return "Mencari Relawan Terdekat...";
      case DispatchState.CLAIMED: return "Relawan Menuju Lokasi";
      case DispatchState.RESOLVED: return "Kasus Selesai Ditangani";
    }
  }
}
