import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/trash_recovery_panel.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/shared/widgets/gallery_components.dart';

void main() {
  testWidgets('unchecked status does not render a recovery notice', (
    tester,
  ) async {
    final h = RecoveryPanelHarness(const TrashRecoveryState());
    await h.open(tester);
    expect(find.byType(GalleryNotice), findsNothing);
    expect(find.byType(GalleryAction), findsNothing);
    expect(h.controller.checks, 0);
  });

  testWidgets('resolved status hides the panel', (tester) async {
    final h = RecoveryPanelHarness(const TrashRecoveryState(checked: true));
    await h.open(tester);
    expect(find.byType(GalleryNotice), findsNothing);
    expect(find.byType(GalleryAction), findsNothing);
  });

  testWidgets('busy status announces checking and has no manual action', (
    tester,
  ) async {
    final h = RecoveryPanelHarness(const TrashRecoveryState(busy: true));
    await h.open(tester);
    expect(find.text(h.l10n.recoveryChecking), findsOneWidget);
    expect(find.byType(GalleryLoadingIndicator), findsOneWidget);
    expect(find.byType(GalleryAction), findsNothing);
    expect(h.controller.checks, 0);
  });

  testWidgets('blocked status offers only a read-only manual check', (
    tester,
  ) async {
    final h = RecoveryPanelHarness(
      const TrashRecoveryState(checked: true, blocked: true),
    );
    await h.open(tester);
    expect(find.text(h.l10n.recoveryPending), findsOneWidget);
    expect(find.text(h.l10n.recoveryCheckStatus), findsOneWidget);
    expect(find.byType(GalleryAction), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(h.controller.checks, 0);

    await tester.tap(find.text(h.l10n.recoveryCheckStatus));
    await tester.pump();
    expect(h.controller.checks, 1);
    expect(find.byType(GalleryAction), findsNothing);
    expect(find.text(h.l10n.recoveryChecking), findsOneWidget);

    h.controller.publish(const TrashRecoveryState(checked: true));
    await tester.pump();
    expect(find.byType(GalleryNotice), findsNothing);
    expect(find.byType(GalleryAction), findsNothing);
  });

  testWidgets('read failures preserve uncertainty with a status check action', (
    tester,
  ) async {
    final h = RecoveryPanelHarness(
      const TrashRecoveryState(
        checked: true,
        blocked: true,
        failure: Failure.storageUnavailable,
      ),
    );
    await h.open(tester);
    expect(find.text(h.l10n.recoveryPending), findsOneWidget);
    expect(find.text(h.l10n.recoveryCheckFailed), findsOneWidget);
    expect(find.text(h.l10n.recoveryCheckStatus), findsOneWidget);
    expect(find.text(Failure.storageUnavailable.name), findsNothing);
  });

  for (final language in ['tr', 'en']) {
    for (final busy in [false, true]) {
      testWidgets('$language busy=$busy fits 320px at 200 percent text', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final h = RecoveryPanelHarness(
          TrashRecoveryState(
            checked: true,
            blocked: true,
            busy: busy,
            failure: busy ? null : Failure.storageUnavailable,
          ),
        );
        await h.open(tester, language: language, scale: 2);
        if (!busy) {
          await tester.ensureVisible(find.text(h.l10n.recoveryCheckStatus));
          await tester.pump();
          await tester.tap(find.text(h.l10n.recoveryCheckStatus));
          await tester.pump();
          expect(h.controller.checks, 1);
        } else {
          expect(find.byType(GalleryAction), findsNothing);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}

class RecoveryPanelHarness {
  RecoveryPanelHarness(TrashRecoveryState initial)
    : controller = ControlledRecoveryController(initial);

  final ControlledRecoveryController controller;
  late GalleryLocalizations l10n;

  Future<void> open(
    WidgetTester tester, {
    String language = 'en',
    double scale = 1,
  }) async {
    final container = ProviderContainer(
      overrides: [
        trashRecoveryControllerProvider.overrideWith(() => controller),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: GalleryTheme.light,
          locale: Locale(language),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              l10n = GalleryLocalizations.of(context);
              return Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(GalleryLayout.inset),
                  child: const TrashRecoveryPanel(),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

class ControlledRecoveryController extends TrashRecoveryController {
  ControlledRecoveryController(this.initial);

  final TrashRecoveryState initial;
  var checks = 0;

  @override
  TrashRecoveryState build() => initial;

  void publish(TrashRecoveryState next) => state = next;

  @override
  Future<void> check() async {
    checks++;
    state = const TrashRecoveryState(busy: true, checked: true, blocked: true);
  }
}
