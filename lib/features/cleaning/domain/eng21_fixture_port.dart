import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import 'review_repository.dart';
import 'trash_operation_repository.dart';

enum Eng21Scenario { cancelFirst, partialSecond, completeRemaining }

extension Eng21ScenarioDetails on Eng21Scenario {
  String get sessionId => 'eng21-acceptance-$name';
  int get count => this == Eng21Scenario.completeRemaining ? 101 : 201;
  int get maxRequests => this == Eng21Scenario.cancelFirst ? 1 : 2;
  String get label => switch (this) {
    Eng21Scenario.cancelFirst => '1. İlk partide iptal · 201 test görseli',
    Eng21Scenario.partialSecond => '2. İlk 100 onay, ikinci 100 iptal',
    Eng21Scenario.completeRemaining => '3. Kalan 101 test görselini tamamla',
  };
  bool accepts(TrashExecutionReport r) =>
      r.unknown == 0 &&
      r.failed == 0 &&
      switch (this) {
        Eng21Scenario.cancelFirst =>
          r.success == 0 && r.cancelled == 100 && r.notRequested == 101,
        Eng21Scenario.partialSecond =>
          r.success == 100 && r.cancelled == 100 && r.notRequested == 1,
        Eng21Scenario.completeRemaining =>
          r.success == 101 && r.cancelled == 0 && r.notRequested == 0,
      };
}

final class Eng21FixtureProgress {
  Eng21FixtureProgress({
    required Map<Eng21Scenario, TrashExecutionReport> reports,
    required this.pending,
    required this.operations,
  }) : reports = Map.unmodifiable(reports);
  final Map<Eng21Scenario, TrashExecutionReport> reports;
  final bool pending;
  final int operations;
  bool get unexpected {
    var missing = false;
    for (final scenario in Eng21Scenario.values) {
      final report = reports[scenario];
      if (report == null) {
        missing = true;
        continue;
      }
      if (missing || !scenario.accepts(report)) return true;
    }
    return false;
  }

  Eng21Scenario? get next {
    if (pending || unexpected) return null;
    for (final scenario in Eng21Scenario.values) {
      if (!reports.containsKey(scenario)) return scenario;
    }
    return null;
  }

  bool get complete =>
      !pending && !unexpected && reports.length == Eng21Scenario.values.length;
}

/// Debug acceptance only. Never opens the user's product database or galleries.
abstract interface class Eng21FixturePort {
  Future<List<MediaId>?> catalog({bool prepare = false, bool verify = false});
  Future<Eng21FixtureProgress> inspect();
  Future<ReviewSnapshot> stage(Eng21Scenario scenario, List<MediaRef> media);
  Future<bool> committed(String operationId, List<MediaId> media);
  bool contains(MediaId id);
}
