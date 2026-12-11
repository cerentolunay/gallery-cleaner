import '../../../../app/design_tokens.g.dart';

/// Physical left = candidate, right = keep; values are approved token 0.2.
abstract final class SwipeMotion {
  static double _value(String key) =>
      (designTokens['swipe'][key] as num).toDouble();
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
