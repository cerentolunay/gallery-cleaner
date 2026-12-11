import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A process-local reference, not a second session model. Durable discovery is
/// supplied by ENG-23 through the launch projection. No session data is cached.
final class RecentSessionReference {
  const RecentSessionReference(this.id);
  final String id;
}

final recentSessionProvider =
    NotifierProvider<RecentSession, RecentSessionReference?>(RecentSession.new);

class RecentSession extends Notifier<RecentSessionReference?> {
  @override
  RecentSessionReference? build() => null;

  // A fresh reference also refreshes the card after pausing the same session.
  void remember(String id) => state = RecentSessionReference(id);
}
