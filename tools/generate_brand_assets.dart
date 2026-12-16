import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/design_tokens.g.dart';
import 'package:gallery_cleaner/shared/branding/gallery_brand_glyph.dart';

// Flutter's Canvas exports the same vector as the live widget. No image package
// or launcher-icon dependency is needed. Default mode checks generated assets.
const _write = bool.fromEnvironment('WRITE_BRAND_ASSETS');
final _light = (designTokens['color'] as Map)['light'] as Map;
final _dark = (designTokens['color'] as Map)['dark'] as Map;

ui.Color _color(Map palette, String role) => ui.Color(
  int.parse('ff${(palette[role] as String).substring(1)}', radix: 16),
);

String _paths(String primary, String secondary, {bool android = false}) {
  final path = GalleryBrandGlyph.leafPathData;
  return List.generate(4, (index) {
    final fill = index.isEven ? primary : secondary;
    if (android) {
      return '    <group android:rotation="${index * 90}">\n'
          '      <path android:fillColor="$fill" android:pathData="$path" />\n'
          '    </group>';
    }
    return '    <path transform="rotate(${index * 90})" fill="$fill" d="$path" />';
  }).join('\n');
}

String _svg({required bool badge}) {
  final side = badge ? 108 : GalleryBrandGlyph.extent;
  final primary = badge ? _light['onPrimary'] : _light['primary'];
  final scale = badge ? 108 * .76 / GalleryBrandGlyph.extent : 1;
  return '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 $side $side">\n'
      '  <title>Gallery Cleaner</title>\n'
      '${badge ? '  <path fill="${_light['primary']}" d="M0 0h108v108H0z" />\n' : ''}'
      '  <g transform="translate(${side / 2} ${side / 2}) scale($scale)">\n'
      '${_paths(primary as String, _light['primaryLight'] as String)}\n'
      '  </g>\n</svg>\n';
}

String _vector({bool monochrome = false, bool splash = false}) {
  final side = splash ? 288 : 108;
  final scale = splash ? 1.1 : .93;
  final primary = splash
      ? '@color/gallery_brand_primary'
      : '@android:color/white';
  final secondary = splash
      ? '@color/gallery_brand_secondary'
      : monochrome
      ? primary
      : '@color/gallery_launcher_secondary';
  return '<?xml version="1.0" encoding="utf-8"?>\n'
      '<!-- Generated from GalleryBrandGlyph; regenerate with tools/generate_brand_assets.dart. -->\n'
      '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
      '    android:width="${side}dp" android:height="${side}dp"\n'
      '    android:viewportWidth="$side" android:viewportHeight="$side">\n'
      '  <group android:translateX="${side / 2}" android:translateY="${side / 2}"\n'
      '      android:scaleX="$scale" android:scaleY="$scale">\n'
      '${_paths(primary, secondary, android: true)}\n'
      '  </group>\n</vector>\n';
}

String _androidColors({required bool dark}) {
  final palette = dark ? _dark : _light;
  return '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
      '${dark ? '' : '    <color name="gallery_launcher_background">${_light['primary']}</color>\n    <color name="gallery_launcher_secondary">${_light['primaryLight']}</color>\n'}'
      '    <color name="gallery_brand_primary">${palette['primary']}</color>\n'
      '    <color name="gallery_brand_secondary">${palette['primaryLight']}</color>\n'
      '    <color name="gallery_launch_background">${palette['background']}</color>\n'
      '</resources>\n';
}

String _iosBackground() {
  final colors = [
    for (final dark in [false, true])
      {
        'idiom': 'universal',
        'color': {
          'color-space': 'srgb',
          'components': {
            for (final (index, channel) in ['red', 'green', 'blue'].indexed)
              channel:
                  (int.parse(
                            ((dark ? _dark : _light)['background'] as String)
                                .substring(1 + index * 2, 3 + index * 2),
                            radix: 16,
                          ) /
                          255)
                      .toStringAsFixed(6),
            'alpha': '1.000',
          },
        },
        if (dark)
          'appearances': [
            {'appearance': 'luminosity', 'value': 'dark'},
          ],
      },
  ];
  return '${const JsonEncoder.withIndent('  ').convert({
    'colors': colors,
    'info': {'author': 'xcode', 'version': 1},
  })}\n';
}

Future<void> _text(String path, String expected) async {
  final file = File(path);
  if (_write) {
    await file.parent.create(recursive: true);
    await file.writeAsString(expected);
  } else {
    expect(file.existsSync(), isTrue, reason: path);
    expect(
      file.readAsStringSync().replaceAll('\r\n', '\n'),
      expected,
      reason: path,
    );
  }
}

// App Store default bitmap icons must not have an alpha channel. Encode the
// opaque Canvas export as true RGB PNG, retaining alpha only for splash/marks.
Uint8List _rgbPng(ByteData pixels, int size) {
  final raw = pixels.buffer.asUint8List(
    pixels.offsetInBytes,
    pixels.lengthInBytes,
  );
  final scanlines = BytesBuilder();
  for (var y = 0; y < size; y++) {
    scanlines.addByte(0);
    for (var x = 0; x < size; x++) {
      final offset = (y * size + x) * 4;
      if (raw[offset + 3] != 255) throw StateError('Opaque icon required');
      scanlines.add(raw.sublist(offset, offset + 3));
    }
  }
  Uint8List chunk(String type, List<int> data) {
    final payload = Uint8List.fromList([...ascii.encode(type), ...data]);
    var crc = 0xffffffff;
    for (final byte in payload) {
      crc ^= byte;
      for (var bit = 0; bit < 8; bit++) {
        crc = (crc & 1) == 1 ? 0xedb88320 ^ (crc >> 1) : crc >> 1;
      }
    }
    final header = ByteData(4)..setUint32(0, data.length);
    final checksum = ByteData(4)..setUint32(0, crc ^ 0xffffffff);
    return Uint8List.fromList([
      ...header.buffer.asUint8List(),
      ...payload,
      ...checksum.buffer.asUint8List(),
    ]);
  }

  final header = ByteData(13)
    ..setUint32(0, size)
    ..setUint32(4, size)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  return Uint8List.fromList([
    137,
    80,
    78,
    71,
    13,
    10,
    26,
    10,
    ...chunk('IHDR', header.buffer.asUint8List()),
    ...chunk('IDAT', ZLibEncoder().convert(scanlines.takeBytes())),
    ...chunk('IEND', []),
  ]);
}

Future<void> _png(
  String path,
  int size, {
  bool badge = false,
  bool dark = false,
}) async {
  final file = File(path);
  late final Uint8List expected;
  {
    final palette = dark ? _dark : _light;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    if (badge) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
        ui.Paint()..color = _color(_light, 'primary'),
      );
    }
    final edge = size * (badge ? .76 : 1.0);
    GalleryBrandGlyph.paint(
      canvas,
      ui.Rect.fromCenter(
        center: ui.Offset(size / 2, size / 2),
        width: edge,
        height: edge,
      ),
      primary: _color(palette, badge ? 'onPrimary' : 'primary'),
      secondary: _color(palette, 'primaryLight'),
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    final data = await image.toByteData(
      format: badge ? ui.ImageByteFormat.rawRgba : ui.ImageByteFormat.png,
    );
    if (data == null) throw StateError('Brand export failed');
    expected = badge ? _rgbPng(data, size) : data.buffer.asUint8List();
    if (_write) {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(expected);
    }
    image.dispose();
    picture.dispose();
  }
  expect(file.existsSync(), isTrue, reason: path);
  final bytes = file.readAsBytesSync();
  expect(
    bytes,
    expected,
    reason: '$path differs from the canonical brand export',
  );
  final header = ByteData.sublistView(bytes);
  expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10], reason: path);
  expect(header.getUint32(16), size, reason: path);
  expect(header.getUint32(20), size, reason: path);
  if (badge) expect(bytes[25], 2, reason: '$path must be RGB without alpha');
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  expect(frame.image.width, size);
  expect(frame.image.height, size);
  frame.image.dispose();
  codec.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'canonical brand exports match Android and iOS icon resources',
    () async {
      // Each leaf's control points fit the adaptive icon's central 66dp circle.
      for (final (_, points) in GalleryBrandGlyph.leafCommands) {
        for (var i = 0; i < points.length; i += 2) {
          expect(
            ui.Offset(points[i], points[i + 1]).distance * .93,
            lessThan(33),
          );
        }
      }
      await _text('assets/brand/gallery-cleaner-mark.svg', _svg(badge: false));
      await _text('assets/brand/app-icon.svg', _svg(badge: true));
      await _png('assets/brand/gallery-cleaner-mark.png', 512);
      await _png('assets/brand/app-icon.png', 1024, badge: true);

      const res = 'android/app/src/main/res';
      await _text('$res/values/colors.xml', _androidColors(dark: false));
      await _text('$res/values-night/colors.xml', _androidColors(dark: true));
      await _text('$res/drawable/ic_brand_foreground.xml', _vector());
      await _text(
        '$res/drawable/ic_brand_monochrome.xml',
        _vector(monochrome: true),
      );
      await _text('$res/drawable/ic_brand_splash.xml', _vector(splash: true));
      for (final (density, pixels) in [
        ('mdpi', 48),
        ('hdpi', 72),
        ('xhdpi', 96),
        ('xxhdpi', 144),
        ('xxxhdpi', 192),
      ]) {
        await _png('$res/mipmap-$density/ic_launcher.png', pixels, badge: true);
      }

      const catalog = 'ios/Runner/Assets.xcassets';
      await _text(
        '$catalog/LaunchBackground.colorset/Contents.json',
        _iosBackground(),
      );
      final contents =
          jsonDecode(
                File(
                  '$catalog/AppIcon.appiconset/Contents.json',
                ).readAsStringSync(),
              )
              as Map;
      final icons = <String, int>{};
      for (final item in contents['images'] as List) {
        final pixels =
            double.parse((item['size'] as String).split('x').first) *
            double.parse((item['scale'] as String).replaceAll('x', ''));
        icons[item['filename'] as String] = pixels.round();
      }
      for (final icon in icons.entries) {
        await _png(
          '$catalog/AppIcon.appiconset/${icon.key}',
          icon.value,
          badge: true,
        );
      }
      for (var scale = 1; scale <= 3; scale++) {
        final suffix = scale == 1 ? '' : '@${scale}x';
        await _png(
          '$catalog/LaunchImage.imageset/LaunchImage$suffix.png',
          60 * scale,
        );
        await _png(
          '$catalog/LaunchImage.imageset/LaunchImage-dark$suffix.png',
          60 * scale,
          dark: true,
        );
      }
    },
  );
}
