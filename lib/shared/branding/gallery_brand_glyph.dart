import 'dart:math' as math;
import 'dart:ui';

/// One vector recipe for the in-app mark and exported platform artwork.
/// Four rounded photo leaves surround an open center; no text at small sizes.
abstract final class GalleryBrandGlyph {
  static const extent = 56.0;
  static const leafCommands = <(String, List<double>)>[
    ('M', [-3, -3]),
    ('L', [-15, -3]),
    ('C', [-22, -3, -25, -8, -25, -15]),
    ('L', [-25, -25]),
    ('L', [-15, -25]),
    ('C', [-8, -25, -3, -22, -3, -15]),
    ('Z', []),
  ];

  static String get leafPathData => leafCommands
      .map(
        (command) =>
            '${command.$1} ${command.$2.map(_number).join(' ')}'.trim(),
      )
      .join(' ');

  static String _number(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  static Path leafPath() {
    final path = Path();
    for (final (kind, points) in leafCommands) {
      switch (kind) {
        case 'M':
          path.moveTo(points[0], points[1]);
        case 'L':
          path.lineTo(points[0], points[1]);
        case 'C':
          path.cubicTo(
            points[0],
            points[1],
            points[2],
            points[3],
            points[4],
            points[5],
          );
        case 'Z':
          path.close();
        default:
          throw StateError('Unsupported brand path command');
      }
    }
    return path;
  }

  static void paint(
    Canvas canvas,
    Rect bounds, {
    required Color primary,
    required Color secondary,
  }) {
    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    final scale = bounds.shortestSide / extent;
    canvas.scale(scale);
    final leaf = leafPath();
    for (var index = 0; index < 4; index++) {
      canvas.drawPath(
        leaf,
        Paint()..color = index.isEven ? primary : secondary,
      );
      canvas.rotate(math.pi / 2);
    }
    canvas.restore();
  }
}
