import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

class ReadingTimerState {
  const ReadingTimerState({
    this.elapsedSeconds = 0,
    this.isRunning = false,
    this.bookId,
  });

  final int elapsedSeconds;
  final bool isRunning;
  final String? bookId;

  ReadingTimerState copyWith({
    int? elapsedSeconds,
    bool? isRunning,
    String? bookId,
    bool clearBookId = false,
  }) => ReadingTimerState(
    elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    isRunning: isRunning ?? this.isRunning,
    bookId: clearBookId ? null : bookId ?? this.bookId,
  );
}

class ReadingTimerController extends Notifier<ReadingTimerState> {
  Timer? _timer;

  @override
  ReadingTimerState build() {
    ref.watch(isAuthenticatedProvider);
    _timer?.cancel();
    _timer = null;
    ref.onDispose(() => _timer?.cancel());
    return const ReadingTimerState();
  }

  void start(String bookId) {
    if (!ref.read(isAuthenticatedProvider)) return;
    if (state.isRunning) return;
    if (state.bookId != null && state.bookId != bookId) {
      reset();
    }
    state = state.copyWith(bookId: bookId, isRunning: true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
    });
  }

  void pause() {
    _timer?.cancel();
    state = state.copyWith(isRunning: false);
  }

  int stopForLogging() {
    pause();
    return state.elapsedSeconds;
  }

  void reset() {
    _timer?.cancel();
    state = const ReadingTimerState();
  }
}

final readingTimerProvider =
    NotifierProvider<ReadingTimerController, ReadingTimerState>(
      ReadingTimerController.new,
    );
