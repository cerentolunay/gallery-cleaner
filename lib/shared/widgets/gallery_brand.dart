import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../l10n/gallery_localizations.dart';

/// Bundled synthetic scenery; never sourced from the user's gallery.
abstract final class GalleryBrandAssets {
  static const coast = 'docs/design/high-fidelity/coast.png';
  static const trail = 'docs/design/prototype/photos/cove-g.png';
  static bool _registered = false;
  static void registerLicenses() {
    if (_registered) return;
    _registered = true;
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(const [
        'Inter',
      ], await rootBundle.loadString('assets/fonts/OFL-Inter.txt'));
    });
  }
}

/// Temporary four-leaf brand symbol drawn as a vector, not a copied screenshot.
class GalleryBrandMark extends StatelessWidget {
  const GalleryBrandMark({this.size = 48, super.key});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _LeafPainter(
          GalleryPalette.of(context)['primary'],
          GalleryPalette.of(context)['primaryLight'],
        ),
      ),
    ),
  );
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter(this.primary, this.light);
  final Color primary;
  final Color light;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 48);
    final leaf = Path()
      ..moveTo(-2, -2)
      ..cubicTo(-17, -1, -22, -8, -21, -21)
      ..cubicTo(-8, -22, -1, -17, -2, -2)
      ..close();
    for (var index = 0; index < 4; index++) {
      canvas.drawPath(leaf, Paint()..color = index < 2 ? primary : light);
      canvas.rotate(math.pi / 2);
    }
  }

  @override
  bool shouldRepaint(_LeafPainter old) =>
      old.primary != primary || old.light != light;
}

class GalleryPhotoComposition extends StatelessWidget {
  const GalleryPhotoComposition({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, 320.0);
        final palette = GalleryPalette.of(context);
        Widget photo(String asset, double rotation, double offset) => Align(
          alignment: Alignment(offset, 0),
          child: Transform.rotate(
            angle: rotation,
            child: Container(
              width: width * .64,
              height: constraints.maxHeight * .86,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: palette['surface'],
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: palette['scrim'].withValues(alpha: .12),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  cacheWidth: 640,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
        );
        return Center(
          child: SizedBox(
            width: width,
            child: Stack(
              children: [
                photo(GalleryBrandAssets.trail, -.18, -.65),
                photo(GalleryBrandAssets.coast, .12, .55),
                photo(GalleryBrandAssets.coast, -.05, 0),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class GallerySplashView extends StatelessWidget {
  const GallerySplashView({super.key});
  @override
  Widget build(BuildContext context) {
    final palette = GalleryPalette.of(context);
    final l10n = GalleryLocalizations.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: .55,
              widthFactor: 1,
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black],
                  stops: [0, .5],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  GalleryBrandAssets.coast,
                  fit: BoxFit.cover,
                  cacheWidth: 960,
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  math.max(32, constraints.maxHeight * .18),
                  24,
                  24,
                ),
                child: Column(
                  children: [
                    const GalleryBrandMark(size: 60),
                    const SizedBox(height: 20),
                    Text(
                      l10n.appTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.brandTagline,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(color: palette['muted']),
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      label: l10n.startupLoading,
                      liveRegion: true,
                      child: SizedBox.square(
                        dimension: 20,
                        child: MediaQuery.disableAnimationsOf(context)
                            ? const Icon(Icons.hourglass_empty, size: 20)
                            : const CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
