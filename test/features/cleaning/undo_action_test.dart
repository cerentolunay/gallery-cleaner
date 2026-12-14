import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/application/undo_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/undo_action.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import '../gallery/support/controlled_gallery_repository.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/controlled_undo_repository.dart';
import 'undo_controller_test.dart' show undoFixtureTarget;

class UndoHarness {
  final repository = ControlledUndoRepository();
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  final gallery = ControlledGalleryRepository();
  UndoTarget? target = undoFixtureTarget();
  bool failLookup = false;
  int lookupCalls = 0, completed = 0;
  late ProviderContainer container;
  Future<void> open(
    WidgetTester tester, {
    String language = 'en',
    bool dark = false,
    double scale = 1,
  }) async {
    container = ProviderContainer(
      overrides: [
        undoDecisionProvider.overrideWithValue(
          UndoDecision(repository, () => '0' * 32),
        ),
        undoTargetProvider.overrideWith((ref, id) async {
          lookupCalls++;
          if (failLookup) throw StateError('Private fixture error');
          return target;
        }),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(gallery),
      ],
    );
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: UndoAction(
                sessionId: 'fixture-session',
                builder: (action, feedback) =>
                    Column(children: [action, ...feedback]),
                onUndone: () => completed++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      container.dispose();
      await gallery.changes.close();
    });
  }
}

void main() {
  testWidgets(
    'first-card/null target disables Undo without a fabricated callback',
    (tester) async {
      final h = UndoHarness()..target = null;
      await h.open(tester);
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
            .onPressed,
        isNull,
      );
      expect(h.repository.commands, isEmpty);
    },
  );
  testWidgets(
    'eligible target uses the real controller and notifies after receipt',
    (tester) async {
      final h = UndoHarness();
      await h.open(tester);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(h.repository.commands.length, 1);
      expect(h.completed, 1);
      expect(
        h.repository.commands.single.targetEventId,
        undoFixtureTarget().eventId,
      );
    },
  );
  testWidgets(
    'pending undo is disabled and permission changes cannot unlock it',
    (tester) async {
      final h = UndoHarness();
      final pending = Completer<Result<UndoReceipt>>();
      h.repository.onUndo = (_) => pending.future;
      await h.open(tester);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
            .onPressed,
        isNull,
      );
      h.permissions.access = accessFor(PermissionState.denied);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      h.permissions.access = accessFor(PermissionState.authorized);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
            .onPressed,
        isNull,
      );
      final c = h.repository.commands.single;
      pending.complete(
        Success(
          UndoReceipt(
            eventId: c.eventId,
            targetEventId: c.targetEventId,
            sequence: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(h.repository.commands.length, 1);
      // Receipt remains real, but stale permission revision must not navigate.
      expect(h.completed, 0);
    },
  );
  testWidgets(
    'uncertain result shows explicit retry and retains command identity',
    (tester) async {
      final h = UndoHarness();
      h.repository.onUndo = (_) async =>
          const Failed(Failure.storageUnavailable);
      await h.open(tester);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('could not be confirmed'), findsOneWidget);
      expect(h.completed, 0);
      expect(h.repository.commands.length, 1);
      final command = h.repository.commands.single;
      h.repository.onUndo = null;
      final retry = GalleryLocalizations.of(
        tester.element(find.byType(UndoAction)),
      ).commonRetry;
      await tester.tap(find.text(retry));
      await tester.pumpAndSettle();
      expect(h.repository.commands.last, same(command));
      expect(h.completed, 1);
    },
  );
  testWidgets('lookup error is private and requires explicit retry', (
    tester,
  ) async {
    final h = UndoHarness()..failLookup = true;
    await h.open(tester);
    expect(find.textContaining('Private fixture'), findsNothing);
    expect(h.lookupCalls, 1);
    expect(h.repository.commands, isEmpty);
    h.failLookup = false;
    final retry = GalleryLocalizations.of(
      tester.element(find.byType(UndoAction)),
    ).commonRetry;
    await tester.tap(find.text(retry));
    await tester.pumpAndSettle();
    expect(h.lookupCalls, 2);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
          .onPressed,
      isNotNull,
    );
  });
  for (final language in ['tr', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        '$language dark=$dark undo fits 320px/200% and exposes semantics',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final semantics = tester.ensureSemantics();
          try {
            final h = UndoHarness();
            await h.open(tester, language: language, dark: dark, scale: 2);
            expect(
              tester
                  .getSemantics(find.byIcon(Icons.undo))
                  .getSemanticsData()
                  .tooltip,
              language == 'tr' ? 'Geri al' : 'Undo',
            );
            expect(tester.takeException(), isNull);
          } finally {
            semantics.dispose();
          }
        },
      );
    }
  }
}
