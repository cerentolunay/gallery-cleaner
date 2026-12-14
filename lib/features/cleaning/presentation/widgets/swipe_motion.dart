import '../../../../app/design_tokens.g.dart';

/// Physical left = candidate, right = keep; values are approved token 0.2.
abstract final class SwipeMotion {
  static double _value(String key) =>
      (designTokens['swipe'][key] as num).toDouble();

  /// y grows with the square of horizontal distance. The same curve is
  /// sampled by the drag, exit and snap back so release has no position jump.
  static double drop({required double dx, required double width}) {
    if (width <= 0 || !width.isFinite || !dx.isFinite) return 0;
    final progress = (dx.abs() / (width * 1.2)).clamp(0.0, 1.0);
    final depth = (width * .32).clamp(0.0, 116.0);
    return depth * progress * progress;
  }

  static bool accepts({
    required double dx,
    required double dy,
    required double velocity,
    required double width,
  }) {
    if (width <= 0 || dx.abs() <= dy.abs()) return false;
    return dx.abs() >= width * _value('distanceFraction') ||
        (dx.abs() >= width * _value('fastFlingMinFraction') &&
            velocity.abs() >= _value('velocityLogicalPxPerSecond') &&
            dx.sign == velocity.sign);
  }
}
