import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/shared/widgets/gallery_components.dart';

Future<void> show(
  WidgetTester tester,
  WidgetBuilder content, {
  String locale = 'en',
  bool dark = false,
  double scale = 1,
  bool reduced = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? GalleryTheme.dark : GalleryTheme.light,
      themeAnimationDuration: Duration.zero,
      locale: Locale(locale),
      supportedLocales: GalleryLocalizations.supportedLocales,
      localizationsDelegates: GalleryLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: reduced,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(GalleryLayout.inset),
            child: Builder(builder: content),
          ),
        ),
      ),
    ),
  );
  if (reduced) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('action activates once and preserves a 48 logical pixel target', (
    tester,
  ) async {
    var calls = 0;
    await show(
      tester,
      (_) => GalleryAction(label: 'Keep', onPressed: () => calls++),
    );
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.text('Keep'));
    expect(calls, 1);
  });

  testWidgets(
    'disabled action exposes its reason and disabled button semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await show(
          tester,
          (_) => const GalleryAction(
            label: 'Continue',
            onPressed: null,
            disabledReason: 'Choose photos first',
          ),
        );
        expect(find.text('Choose photos first'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        expect(
          tester.getSemantics(find.byType(FilledButton)),
          matchesSemantics(
            label: 'Continue',
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
          ),
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('busy action keeps its label and rejects repeated taps', (
    tester,
  ) async {
    var calls = 0;
    await show(
      tester,
      (_) => GalleryAction(
        label: 'Continue',
        onPressed: () => calls++,
        busy: true,
      ),
    );
    await tester.tap(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    expect(calls, 0);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'normal motion uses progress and reduced motion uses a static indicator',
    (tester) async {
      await show(
        tester,
        (_) => const GalleryLoadingIndicator(label: 'Loading'),
        reduced: false,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await show(
        tester,
        (_) => const GalleryLoadingIndicator(label: 'Loading'),
      );
      expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'keyboard focus draws an outer ring distinct from a filled surface',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await show(
        tester,
        (_) => GalleryAction(
          label: 'Continue',
          onPressed: () {},
          focusNode: focus,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus.requestFocus();
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      final context = tester.element(find.byType(GalleryAction));
      final target = GalleryPalette.of(context)['focus'];
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              ((widget.decoration as BoxDecoration).border is Border) &&
              ((widget.decoration as BoxDecoration).border as Border)
                      .top
                      .color ==
                  target,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('primary and decision pressed states have visible feedback', (
    tester,
  ) async {
    await show(
      tester,
      (_) => Column(
        children: [
          GalleryAction(label: 'Continue', onPressed: () {}),
          GalleryAction(
            label: 'Keep',
            onPressed: () {},
            kind: GalleryActionKind.keep,
          ),
        ],
      ),
    );
    final theme = Theme.of(tester.element(find.byType(GalleryAction).first));
    final style = theme.filledButtonTheme.style!;
    expect(
      style.backgroundColor!.resolve({WidgetState.pressed}),
      isNot(style.backgroundColor!.resolve({})),
    );
    final keep = tester.widget<FilledButton>(find.byType(FilledButton).last);
    expect(
      keep.style!.side!.resolve({WidgetState.pressed})!.color,
      isNot(Colors.transparent),
    );
  });

  for (final locale in ['tr', 'en']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$locale dark=$dark text=$scale fits narrow viewport', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await show(
            tester,
            (context) {
              final l10n = GalleryLocalizations.of(context);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GalleryAction(
                    label: l10n.swpAction2,
                    onPressed: () {},
                    kind: GalleryActionKind.candidate,
                  ),
                  GalleryAction(
                    label: l10n.commonContinue,
                    onPressed: null,
                    disabledReason: l10n.previewDisabledReason,
                  ),
                  GalleryNotice(
                    message: l10n.favoriteExplanation,
                    kind: GalleryNoticeKind.protected,
                  ),
                  GalleryNotice(
                    message: l10n.galleryError,
                    kind: GalleryNoticeKind.error,
                  ),
                  const GalleryPhotoPreview(),
                  const GalleryProgress(index: 2, total: 5),
                  GallerySessionCard(
                    title: l10n.reviewCount(3),
                    description: l10n.candidateHelp,
                    actionLabel: l10n.commonContinue,
                    onPressed: () {},
                  ),
                ],
              );
            },
            locale: locale,
            dark: dark,
            scale: scale,
          );
          expect(tester.takeException(), isNull);
          final list = find.byType(SingleChildScrollView);
          await tester.drag(list, const Offset(0, -400));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets(
    'preview discards image bytes while loading and handles invalid images',
    (tester) async {
      await show(
        tester,
        (_) =>
            GalleryPhotoPreview(bytes: Uint8List.fromList([0]), loading: true),
      );
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
      await show(
        tester,
        (_) => GalleryPhotoPreview(bytes: Uint8List.fromList([0])),
      );
      expect(find.text('Preview unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('zero progress is determinate and never divides by zero', (
    tester,
  ) async {
    await show(tester, (_) => const GalleryProgress(index: 0, total: 0));
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0,
    );
    expect(find.text('Photo 0 of 0'), findsOneWidget);
  });

  testWidgets('confirmation can cancel and confirm without native operations', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var confirms = 0;
    var cancels = 0;
    await show(
      tester,
      (_) => GalleryConfirmation(
        title: 'Review',
        message: 'Sample only',
        confirmLabel: 'Continue',
        onConfirm: () => confirms++,
        onCancel: () => cancels++,
      ),
      locale: 'tr',
      scale: 2,
    );
    final cancel = tester.getRect(find.byType(OutlinedButton));
    final confirm = tester.getRect(find.byType(FilledButton));
    final verticalGap = cancel.top > confirm.top
        ? cancel.top - confirm.bottom
        : confirm.top - cancel.bottom;
    expect(verticalGap, greaterThanOrEqualTo(8));
    await tester.tap(find.text('Vazgeç'));
    expect(cancels, 1);
    expect(confirms, 0);
    await tester.tap(find.text('Continue'));
    expect(confirms, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reduced motion duration is zero and normal overlay uses token timing',
    (tester) async {
      late Duration duration;
      await show(tester, (context) {
        duration = GalleryMotion.duration(context, 'overlayMs');
        return const SizedBox();
      });
      expect(duration, Duration.zero);
      await show(tester, (context) {
        duration = GalleryMotion.duration(context, 'overlayMs');
        return const SizedBox();
      }, reduced: false);
      expect(duration, const Duration(milliseconds: 200));
    },
  );
}
