import 'package:flutter/material.dart';

import 'design_tokens.g.dart';

/// Named semantic roles from the approved design JSON.
@immutable
class GalleryPalette extends ThemeExtension<GalleryPalette> {
  GalleryPalette(Map<String, Color> colors) : colors = Map.unmodifiable(colors);
  final Map<String, Color> colors;
  Color operator [](String role) => colors[role]!;

  @override
  GalleryPalette copyWith({Map<String, Color>? colors}) =>
      GalleryPalette({...this.colors, ...?colors});

  @override
  GalleryPalette lerp(covariant GalleryPalette? other, double t) =>
      other == null
      ? this
      : GalleryPalette({
          for (final role in colors.keys)
            role: Color.lerp(this[role], other[role], t)!,
        });

  static GalleryPalette of(BuildContext context) =>
      Theme.of(context).extension<GalleryPalette>()!;
}

abstract final class GalleryLayout {
  static double value(String group, String name) =>
      (designTokens[group][name] as num).toDouble();
  static double get inset => value('layout', 'screenInset');
  static double get gap => value('layout', 'contentGap');
  static double get controlGap => value('layout', 'controlGap');
  static double get controlRadius => value('radius', 'control');
  static double get cardRadius => value('radius', 'card');
  static double get minTap => value('touchTarget', 'sharedLogical');
}

abstract final class GalleryMotion {
  static Duration duration(BuildContext context, String name) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: designTokens['motion'][name] as int);
}

abstract final class GalleryTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final source =
        designTokens['color'][brightness.name] as Map<String, dynamic>;
    Color parseColor(String hex) => Color(
      int.parse(
        hex.length == 9
            ? '${hex.substring(7, 9)}${hex.substring(1, 7)}'
            : 'FF${hex.substring(1)}',
        radix: 16,
      ),
    );
    final palette = GalleryPalette({
      for (final entry in source.entries)
        entry.key: parseColor(entry.value as String),
    });
    // Scrim tokens already include alpha as their final two hex digits.
    final scrim = source['scrim'] as String;
    final colors = palette.copyWith(
      colors: {
        'scrim': Color(
          int.parse(
            '${scrim.substring(7, 9)}${scrim.substring(1, 7)}',
            radix: 16,
          ),
        ),
      },
    );
    TextStyle text(String role) {
      final token = designTokens['typography'][role] as Map<String, dynamic>;
      return TextStyle(
        fontFamily: 'Inter',
        fontSize: (token['size'] as num).toDouble(),
        height: (token['lineHeight'] as num) / (token['size'] as num),
        fontWeight: FontWeight.values[(token['weight'] as int) ~/ 100 - 1],
        color: colors['onSurface'],
      );
    }

    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors['primary'],
          brightness: brightness,
        ).copyWith(
          primary: colors['primary'],
          onPrimary: colors['onPrimary'],
          primaryContainer: colors['primaryContainer'],
          onPrimaryContainer: colors['onSurface'],
          surface: colors['surface'],
          onSurface: colors['onSurface'],
          onSurfaceVariant: colors['muted'],
          outline: colors['outline'],
          outlineVariant: colors['border'],
          surfaceContainerHighest: colors['surfaceAlt'],
          // Design error/onError are container roles. Material error is foreground.
          error: colors['onError'],
          onError: colors['error'],
          errorContainer: colors['error'],
          onErrorContainer: colors['onError'],
          scrim: colors['scrim'],
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(GalleryLayout.controlRadius),
    );
    ButtonStyle style({
      required Color background,
      required Color foreground,
      bool outlined = false,
      bool textOnly = false,
    }) => ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(GalleryLayout.minTap, GalleryLayout.minTap),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: GalleryLayout.inset,
          vertical: GalleryLayout.controlGap + 4,
        ),
      ),
      shape: WidgetStatePropertyAll(shape),
      textStyle: WidgetStatePropertyAll(text('action')),
      animationDuration: Duration.zero,
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors['disabled']
            : states.contains(WidgetState.pressed)
            ? outlined || textOnly
                  ? colors['surfaceAlt']
                  : colors['primaryPressed']
            : background,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors['onDisabled']
            : foreground,
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.focused)
              ? colors['focus']
              : outlined
              ? colors['outline']
              : Colors.transparent,
          width: states.contains(WidgetState.focused)
              ? GalleryLayout.value('layout', 'focusRingWidth')
              : 1,
        ),
      ),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors['background'],
      extensions: [colors],
      textTheme: TextTheme(
        headlineLarge: text('title'),
        headlineSmall: text('heading'),
        titleLarge: text('heading'),
        titleMedium: text('body'),
        bodyLarge: text('body'),
        bodyMedium: text('body'),
        bodySmall: text('supporting'),
        labelLarge: text('action'),
        labelMedium: text('supporting'),
        labelSmall: text('finePrint'),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors['background'],
        foregroundColor: colors['onSurface'],
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text('heading'),
        toolbarHeight: 64,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: style(
          background: colors['primary'],
          foreground: colors['onPrimary'],
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: style(
          background: colors['surface'],
          foreground: colors['onSurface'],
          outlined: true,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: style(
          background: Colors.transparent,
          foreground: colors['primary'],
          textOnly: true,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors['surface'],
        elevation: GalleryLayout.value('elevation', 'card'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GalleryLayout.cardRadius),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors['border'], thickness: 1),
      listTileTheme: ListTileThemeData(
        iconColor: colors['primary'],
        textColor: colors['onSurface'],
        contentPadding: EdgeInsets.symmetric(
          horizontal: GalleryLayout.inset,
          vertical: 4,
        ),
        minVerticalPadding: 12,
        shape: shape,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors['surface'],
        indicatorColor: colors['primaryContainer'],
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text('finePrint').copyWith(
            color: states.contains(WidgetState.selected)
                ? colors['primary']
                : colors['muted'],
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors['primary']
                : colors['muted'],
            size: 24,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors['surface'],
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors['primary'],
        linearTrackColor: colors['surfaceAlt'],
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GalleryLayout.controlRadius),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GalleryLayout.controlRadius),
          borderSide: BorderSide(
            color: colors['focus'],
            width: GalleryLayout.value('layout', 'focusRingWidth'),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors['surface'],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            GalleryLayout.value('radius', 'overlay'),
          ),
        ),
      ),
    );
  }
}
