import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/database_providers.dart';
import '../../core/result.dart';
import 'data/drift_session_results_repository.dart';
import 'domain/session_results_repository.dart';
import 'trash_recovery_providers.dart';

final sessionResultsRepositoryProvider = Provider<SessionResultsRepository>(
  (ref) => DriftSessionResultsRepository(ref.watch(appDatabaseProvider)),
);
final sessionResultProvider = FutureProvider.autoDispose
    .family<SessionResult?, String>((ref, id) async {
      ref.watch(trashRecoveryControllerProvider);
      // A settled recovery updates persisted receipts and session status.
      final result = await ref
          .watch(sessionResultsRepositoryProvider)
          .detail(id);
      if (result is Success<SessionResult?>) return result.value;
      throw StateError('Session result unavailable');
    }, retry: (_, _) => null);
final sessionHistoryPageProvider = FutureProvider.autoDispose
    .family<SessionHistoryPage, SessionHistoryCursor?>((ref, after) async {
      ref.watch(trashRecoveryControllerProvider);
      final result = await ref
          .watch(sessionResultsRepositoryProvider)
          .history(after: after);
      if (result is Success<SessionHistoryPage>) return result.value;
      throw StateError('Session history unavailable');
    }, retry: (_, _) => null);
