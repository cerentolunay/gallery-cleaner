import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/session_preparation.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

class _SessionRepository implements SessionRepository {
  Completer<Result<CleaningSession>>? _pending;
  Completer<Result<CleaningSession>> get pending =>
      _pending ??= Completer<Result<CleaningSession>>();
  SnapshotCancellation? cancellation;
  int starts = 0;
  @override
  Future<Result<CleaningSession>> start(
    GalleryFilter filter, {
    SnapshotCancellation? cancellation,
    void Function(int prepared)? onProgress,
  }) {
    starts++;
    this.cancellation = cancellation;
    onProgress?.call(50);
    return pending.future;
  }

  @override
  Future<Result<CleaningSession?>> load(String id) async => const Success(null);
  @override
  Future<Result<SessionPosition?>> position(String id) async =>
      const Success(null);
  @override
  Future<Result<CleaningSession>> transition(
    String id,
    SessionTransition command, {
    required int expectedRevision,
  }) async => const Failed(Failure.invalidSessionState);
}

CleaningSession _session() => CleaningSession(
  id: 'synthetic-session',
  filter: GalleryFilter(),
  status: CleaningSessionStatus.active,
  revision: 0,
  cursor: 0,
  createdAt: DateTime.utc(2026, 12, 10),
  updatedAt: DateTime.utc(2026, 12, 10),
);

void main() {
  late ProviderContainer container;
  late ControlledGalleryRepository gallery;
  late _SessionRepository sessions;
  late FakeGalleryPermissionGateway permission;
  late List<CleaningSession> created;
  int backCalls = 0;

  void initialize() {
    gallery = ControlledGalleryRepository();
    sessions = _SessionRepository();
    permission = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    created = [];
    backCalls = 0;
    container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(gallery),
        galleryPermissionGatewayProvider.overrideWithValue(permission),
        sessionRepositoryProvider.overrideWithValue(sessions),
      ],
    );
  }

  tearDown(() async {
    container.dispose();
    await gallery.changes.close();
  });

  Future<void> open(
    WidgetTester tester, {
    String locale = 'en',
    double scale = 1,
  }) async {
    initialize();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: GalleryTheme.light,
          locale: Locale(locale),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: FilterScreen(
            onBack: () => backCalls++,
            onSessionStarted: created.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final show = find.text(
      locale == 'tr' ? 'Fotoğrafları göster' : 'Show photos',
    );
    await tester.ensureVisible(show);
    await tester.pumpAndSettle();
    await tester.tap(show);
    await tester.pumpAndSettle();
    final next = find.text(locale == 'tr' ? 'Devam' : 'Continue');
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'loading locks duplicate start and cancellation waits for rollback',
    (tester) async {
      await open(tester);
      expect(find.text('Preparing your library'), findsOneWidget);
      expect(created, isEmpty);
      container
          .read(sessionPreparationProvider.notifier)
          .start(GalleryFilter());
      expect(sessions.starts, 1);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(sessions.cancellation!.isCancelled, isTrue);
      expect(backCalls, 0);
      sessions.pending.complete(const Failed(Failure.cancelled));
      await tester.pumpAndSettle();
      expect(backCalls, 1);
      expect(created, isEmpty);
    },
  );

  testWidgets(
    'commit winning cancellation navigates once and does not go back',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      sessions.pending.complete(Success(_session()));
      await tester.pumpAndSettle();
      expect(created, hasLength(1));
      expect(backCalls, 0);
      expect(created.single.cursor, 0);
    },
  );

  testWidgets('storage failure shows safe error with retryable continue', (
    tester,
  ) async {
    await open(tester);
    sessions.pending.complete(const Failed(Failure.storageUnavailable));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The session could not be prepared. Your photos have not changed. Try again.',
      ),
      findsOneWidget,
    );
    expect(created, isEmpty);
    expect(container.read(sessionPreparationProvider).busy, isFalse);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets(
    'permission revocation cancels and rejects a late created callback',
    (tester) async {
      await open(tester);
      permission.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(sessions.cancellation!.isCancelled, isTrue);
      sessions.pending.complete(Success(_session()));
      await tester.pumpAndSettle();
      expect(created, isEmpty);
    },
  );

  testWidgets(
    'disposed filter cancels pending preparation and ignores result',
    (tester) async {
      await open(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(sessions.cancellation!.isCancelled, isTrue);
      sessions.pending.complete(Success(_session()));
      await tester.pumpAndSettle();
      expect(created, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final locale in ['tr', 'en']) {
    testWidgets(
      '$locale preparation fits 320px / 200% text with reduced motion and labelled cancel',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantics = tester.ensureSemantics();
        try {
          await open(tester, locale: locale, scale: 2);
          final cancel = find.text(locale == 'tr' ? 'Vazgeç' : 'Cancel');
          await tester.ensureVisible(cancel);
          await tester.pumpAndSettle();
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(
            find.bySemanticsLabel(locale == 'tr' ? 'Vazgeç' : 'Cancel'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await tester.tap(cancel);
          sessions.pending.complete(const Failed(Failure.cancelled));
          await tester.pumpAndSettle();
          expect(backCalls, 1);
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
