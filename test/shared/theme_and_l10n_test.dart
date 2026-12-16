import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/design_tokens.g.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

void main() {
  test('generated tokens match the approved JSON source exactly', () {
    final source = jsonDecode(
      File('docs/design/tokens/theme.json').readAsStringSync(),
    );
    expect(designTokens, source);
    expect(source['status'], 'approved');
  });

  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.light
        ? GalleryTheme.light
        : GalleryTheme.dark;
    test('$brightness applies semantic palettes with readable contrast', () {
      final palette = theme.extension<GalleryPalette>()!;
      final pairs = [
        ('onSurface', 'surface'),
        ('onSurface', 'background'),
        ('onSurface', 'surfaceAlt'),
        ('muted', 'background'),
        ('muted', 'surface'),
        ('muted', 'surfaceAlt'),
        ('onPrimary', 'primary'),
        ('onPrimary', 'primaryPressed'),
        ('onKeep', 'keep'),
        ('onCandidate', 'candidate'),
        ('onError', 'error'),
        ('onWarning', 'warning'),
        ('onDisabled', 'disabled'),
      ];
      for (final (foreground, background) in pairs) {
        final a = palette[foreground].computeLuminance();
        final b = palette[background].computeLuminance();
        final ratio = ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $foreground/$background',
        );
      }
      for (final role in ['focus', 'outline']) {
        for (final surface in ['surface', 'background']) {
          final a = palette[role].computeLuminance();
          final b = palette[surface].computeLuminance();
          final ratio = ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
          expect(ratio, greaterThanOrEqualTo(3), reason: '$role/$surface');
        }
      }
      expect(theme.scaffoldBackgroundColor, palette['background']);
      expect(theme.colorScheme.primary, palette['primary']);
      expect(theme.colorScheme.errorContainer, palette['error']);
      expect(theme.textTheme.bodyMedium!.fontSize, 16);
      expect(palette['scrim'].a, inInclusiveRange(0.59, 0.71));
    });
  }

  test(
    'theme interpolation preserves exact endpoints and all semantic roles',
    () {
      final light = GalleryTheme.light.extension<GalleryPalette>()!;
      final dark = GalleryTheme.dark.extension<GalleryPalette>()!;
      expect(light.lerp(dark, 0).colors, light.colors);
      expect(light.lerp(dark, 1).colors, dark.colors);
      expect(light.lerp(dark, 0.5).colors.keys, light.colors.keys);
      expect(
        light.copyWith(colors: {'focus': Colors.red})['focus'],
        Colors.red,
      );
    },
  );

  test('TR and EN have matching message keys and typed ICU placeholders', () {
    Map<String, dynamic> arb(String locale) =>
        jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
            as Map<String, dynamic>;
    final english = arb('en');
    final turkish = arb('tr');
    expect(
      turkish.keys.where((key) => !key.startsWith('@')).toSet(),
      english.keys.where((key) => !key.startsWith('@')).toSet(),
    );
    expect(english['@sessionProgress']['placeholders']['index']['type'], 'int');
    expect(
      english['@photoCaptureDate']['placeholders']['date']['type'],
      'DateTime',
    );
    expect(
      english['@photoSizeEstimate']['placeholders']['formattedSize']['type'],
      'String',
    );
  });

  testWidgets('plural, date and number placeholders use the selected locale', (
    tester,
  ) async {
    for (final locale in ['en', 'tr']) {
      late GalleryLocalizations l10n;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              l10n = GalleryLocalizations.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        l10n.reviewCount(0),
        locale == 'en' ? 'No candidates' : 'Aday yok',
      );
      expect(l10n.reviewCount(1), locale == 'en' ? '1 candidate' : '1 aday');
      expect(l10n.reviewCount(3), locale == 'en' ? '3 candidates' : '3 aday');
      expect(l10n.sessionProgress(2, 5), contains('5'));
      expect(l10n.photoSizeEstimate('1 MB'), contains('1 MB'));
      expect(l10n.photoCaptureDate(DateTime(2026, 12, 8)), contains('2026'));
    }
  });
}
