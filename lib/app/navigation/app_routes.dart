import '../../features/cleaning/domain/cleaning_session.dart';

abstract final class AppRoutes {
  static const launch = '/launch';
  static const welcome = '/welcome';
  static const permission = '/permission';
  static const home = '/home';
  static const filter = '/filter';
  static const history = '/history';
  static const settings = '/settings';
  static const sessionUnavailable = '/session-unavailable';
  static String session(String id) => '/session/${Uri.encodeComponent(id)}';
  static String review(String id) => '${session(id)}/review';
  static String result(String id) => '${session(id)}/result';
}

String sessionDestination(CleaningSession session) => switch (session.status) {
  CleaningSessionStatus.active ||
  CleaningSessionStatus.paused => AppRoutes.session(session.id),
  CleaningSessionStatus.review => AppRoutes.review(session.id),
  _ => AppRoutes.result(session.id),
};

bool blocksEditing(CleaningSession? session) =>
    session != null &&
    (session.status == CleaningSessionStatus.executing ||
        session.status == CleaningSessionStatus.recoveryRequired);
