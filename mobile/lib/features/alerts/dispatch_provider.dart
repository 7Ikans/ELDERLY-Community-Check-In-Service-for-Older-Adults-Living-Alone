import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DispatchState { searching, claimed, resolved }

class DispatchStateNotifier extends StateNotifier<DispatchState> {
  DispatchStateNotifier() : super(DispatchState.searching);

  void updateState(DispatchState newState) => state = newState;
}

final dispatchProvider =
    StateNotifierProvider<DispatchStateNotifier, DispatchState>(
  (ref) => DispatchStateNotifier(),
);
