import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DispatchState { SEARCHING, CLAIMED, RESOLVED }

class DispatchStateNotifier extends StateNotifier<DispatchState> {
  DispatchStateNotifier() : super(DispatchState.SEARCHING);

  void updateState(DispatchState newState) => state = newState;
}

final dispatchProvider = StateNotifierProvider<DispatchStateNotifier, DispatchState>(
  (ref) => DispatchStateNotifier(),
);
