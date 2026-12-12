import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/app_preferences.dart';
import '../domain/preferences_repository.dart';

enum PreferencesProblem { loadFailed, saveFailed }

final class PreferencesState {
  const PreferencesState({
    this.value,
    this.loading = false,
    this.saving = false,
    this.failure,
    this.problem,
  });
  final AppPreferences? value;
  final bool loading, saving;
  final Failure? failure;
  final PreferencesProblem? problem;
}

/// Serializes independent patches; persisted values are published only after
/// acknowledgement. A failed save keeps the last committed appearance/locale.
class PreferencesController extends Notifier<PreferencesState> {
  PreferencesController({required this.repositoryProvider});
  final Provider<PreferencesRepository> repositoryProvider;
  Future<void> _tail = Future.value();
  int _generation = 0;

  @override
  PreferencesState build() {
    ref.watch(repositoryProvider);
    final generation = ++_generation;
    // A replacement repository must not wait for abandoned IO from its predecessor.
    _tail = Future.value();
    ref.onDispose(() => _generation++);
    scheduleMicrotask(() {
      if (ref.mounted && generation == _generation) unawaited(load());
    });
    return const PreferencesState(loading: true);
  }

  Future<bool> load() =>
      _enqueue((repository) => repository.read(), loading: true);
  Future<bool> setTheme(AppTheme theme) =>
      _enqueue((repository) => repository.setTheme(theme));
  Future<bool> setLanguage(AppLanguage language) =>
      _enqueue((repository) => repository.setLanguage(language));
  Future<bool> markWelcomeComplete() =>
      _enqueue((repository) => repository.markWelcomeComplete());

  Future<bool> _enqueue(
    Future<Result<AppPreferences>> Function(PreferencesRepository) action, {
    bool loading = false,
  }) {
    final generation = _generation;
    final repository = ref.read(repositoryProvider);
    final next = _tail.then((_) async {
      if (!ref.mounted || generation != _generation) return false;
      final committed = state.value;
      state = PreferencesState(
        value: committed,
        loading: loading,
        saving: !loading,
      );
      Result<AppPreferences> result;
      try {
        result = await action(repository);
      } catch (_) {
        result = const Failed(Failure.storageUnavailable);
      }
      if (!ref.mounted || generation != _generation) return false;
      if (result is Success<AppPreferences>) {
        state = PreferencesState(value: result.value);
        return true;
      }
      state = PreferencesState(
        value: committed,
        failure: (result as Failed<AppPreferences>).failure,
        problem: loading
            ? PreferencesProblem.loadFailed
            : PreferencesProblem.saveFailed,
      );
      return false;
    });
    _tail = next.then<void>((_) {});
    return next;
  }
}
