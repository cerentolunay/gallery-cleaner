import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/database_providers.dart';
import 'application/preferences_controller.dart';
import 'data/drift_preferences_repository.dart';
import 'domain/preferences_repository.dart';

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => DriftPreferencesRepository(database: ref.watch(appDatabaseProvider)),
);

final preferencesControllerProvider =
    NotifierProvider<PreferencesController, PreferencesState>(
      () => PreferencesController(
        repositoryProvider: preferencesRepositoryProvider,
      ),
    );
