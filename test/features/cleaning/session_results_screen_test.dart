import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_results_repository.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/history_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/result_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/session_history_tile.dart';
import 'package:gallery_cleaner/features/cleaning/session_results_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_gateway_provider.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    await loader.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets(
    'result shows final decisions, separate outcomes and potential metadata bytes',
    (tester) async {
      final h = ResultsHarness();
      await h.open(tester);
      final semantics = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(h.l10n.resultDecisionCounts(10, 8, 2, 6, 2)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(h.l10n.trashCounts(2, 1, 1, 1, 1)),
        findsOneWidget,
      );
      for (final label in [
        h.l10n.resultInspected,
        h.l10n.resultKept,
        h.l10n.resultVerifiedTrash,
        h.l10n.resultCancelled,
        h.l10n.resultFailed,
        h.l10n.resultUnknown,
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text(h.l10n.resultPotentialBytes(1234, 1)), findsOneWidget);
      expect(find.text(h.l10n.resultPotentialHelp), findsOneWidget);
      expect(find.text('fixture-private-session'), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(h.repository.clearCalls, 0);
      semantics.dispose();
    },
  );

  testWidgets('result failure retries only the local summary read', (
    tester,
  ) async {
    final h = ResultsHarness();
    h.repository.failDetail = true;
    await h.open(tester);
    expect(find.text(h.l10n.resultLoadError), findsOneWidget);
    h.repository.failDetail = false;
    await h.tap(tester, h.l10n.commonRetry);
    expect(h.repository.detailCalls, 2);
    expect(find.text(h.l10n.resultLoadError), findsNothing);
  });

  testWidgets(
    'result status follows verified, partial, cancelled and unknown evidence',
    (tester) async {
      for (final scenario in [
        (
          result: resultFixture(
            status: CleaningSessionStatus.completed,
            success: 6,
            cancelled: 0,
            failed: 0,
            unknown: 0,
            notRequested: 0,
          ),
          icon: Icons.check_rounded,
          label: 'completed',
        ),
        (
          result: resultFixture(unknown: 0),
          icon: Icons.remove_circle_outline_rounded,
          label: 'partial',
        ),
        (
          result: resultFixture(
            success: 0,
            cancelled: 2,
            failed: 0,
            unknown: 0,
          ),
          icon: Icons.close_rounded,
          label: 'cancelled',
        ),
        (
          result: resultFixture(status: CleaningSessionStatus.completed),
          icon: Icons.help_outline_rounded,
          label: 'unknown',
        ),
      ]) {
        final h = ResultsHarness();
        h.repository.items
          ..clear()
          ..add(scenario.result);
        await h.open(tester);
        final label = switch (scenario.label) {
          'completed' => h.l10n.resultCompleted,
          'partial' => h.l10n.resultPartial,
          'cancelled' => h.l10n.resultCancelledTitle,
          _ => h.l10n.resultRecoveryRequired,
        };
        expect(find.text(label), findsOneWidget);
        expect(find.byIcon(scenario.icon), findsOneWidget);
        if (scenario.label == 'unknown') {
          expect(find.byIcon(Icons.check_rounded), findsNothing);
        }
        expect(find.textContaining('fixture-private'), findsNothing);
      }
    },
  );

  testWidgets(
    'unrecognized journal overrides completed status and keeps the uncertainty explanation',
    (tester) async {
      final h = ResultsHarness();
      h.repository.items
        ..clear()
        ..add(
          resultFixture(
            status: CleaningSessionStatus.completed,
            unknown: 0,
            journalUnrecognized: true,
          ),
        );
      await h.open(tester);
      expect(find.text(h.l10n.resultRecoveryRequired), findsOneWidget);
      expect(find.text(h.l10n.resultJournalUnrecognized), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    },
  );

  testWidgets(
    'history preserves chronological rows and retries only local reads on error',
    (tester) async {
      final h = ResultsHarness();
      h.repository.items.add(
        resultFixture(
          id: 'fixture-older',
          updatedAt: DateTime.utc(2026, 12, 9),
        ),
      );
      h.repository.failHistory = true;
      await h.open(tester, history: true);
      expect(find.text(h.l10n.resultLoadError), findsOneWidget);
      h.repository.failHistory = false;
      await h.tap(tester, h.l10n.commonRetry);
      expect(find.byType(SessionHistoryTile), findsNWidgets(2));
      expect(find.byType(Card), findsNothing);
      final dates = [DateTime.utc(2026, 12, 10), DateTime.utc(2026, 12, 9)]
          .map((date) => find.text(h.l10n.historySessionDate(date.toLocal())))
          .toList();
      expect(
        tester.getTopLeft(dates.first).dy,
        lessThan(tester.getTopLeft(dates.last).dy),
      );
      expect(h.repository.clearCalls, 0);
      expect(h.repository.detailCalls, 0);
    },
  );

  testWidgets('empty history is explicit and cannot be cleared', (
    tester,
  ) async {
    final h = ResultsHarness();
    h.repository.items.clear();
    await h.open(tester, history: true);
    expect(find.text(h.l10n.historyEmpty), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, h.l10n.historyClear),
          )
          .onPressed,
      isNull,
    );
    expect(h.repository.clearCalls, 0);
  });

  testWidgets(
    'history clear cancel never writes; explicit confirm clears only local history',
    (tester) async {
      final h = ResultsHarness();
      await h.open(tester, history: true);
      await h.tap(tester, h.l10n.historyClear);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(h.repository.clearCalls, 0);
      await h.tap(tester, h.l10n.commonCancel);
      expect(h.repository.clearCalls, 0);
      await h.tap(tester, h.l10n.historyClear);
      await tester.tap(find.widgetWithText(FilledButton, h.l10n.historyClear));
      await tester.pumpAndSettle();
      expect(h.repository.clearCalls, 1);
      expect(find.text(h.l10n.historyCleared(1)), findsOneWidget);
      expect(find.text(h.l10n.historyEmpty), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets(
    'failed clear preserves visible history and shows generic failure',
    (tester) async {
      final h = ResultsHarness();
      h.repository.onClear = () async => const Failed(Failure.busy);
      await h.open(tester, history: true);
      await h.tap(tester, h.l10n.historyClear);
      await tester.tap(find.widgetWithText(FilledButton, h.l10n.historyClear));
      await tester.pumpAndSettle();
      expect(find.text(h.l10n.historyClearFailed), findsOneWidget);
      expect(h.repository.items, hasLength(1));
    },
  );

  testWidgets(
    'clear is single flight and blocked while its commit is pending',
    (tester) async {
      final h = ResultsHarness(), pending = Completer<Result<int>>();
      h.repository.onClear = () => pending.future;
      await h.open(tester, history: true);
      await h.tap(tester, h.l10n.historyClear);
      await tester.tap(find.widgetWithText(FilledButton, h.l10n.historyClear));
      await tester.pumpAndSettle();
      expect(h.repository.clearCalls, 1);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, h.l10n.historyClear),
            )
            .onPressed,
        isNull,
      );
      pending.complete(const Success(1));
      await tester.pumpAndSettle();
      expect(h.repository.clearCalls, 1);
    },
  );

  testWidgets('recovery blocks clear while allowing read-only history detail', (
    tester,
  ) async {
    final h = ResultsHarness(blocked: true);
    await h.open(tester, history: true);
    await tester.scrollUntilVisible(find.text(h.l10n.historyClear), 200);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, h.l10n.historyClear),
          )
          .onPressed,
      isNull,
    );
    await h.tap(tester, h.l10n.homeViewSession);
    expect(h.opened, ['fixture-private-session']);
    expect(h.repository.clearCalls, 0);
  });

  testWidgets(
    'history paging replaces the page and retains a previous cursor',
    (tester) async {
      final h = ResultsHarness();
      final cursor = SessionHistoryCursor(
        updatedAt: DateTime.utc(2026, 12, 10),
        sessionId: 'fixture-second',
      );
      h.repository.pages = {
        null: SessionHistoryPage(items: [resultFixture()], next: cursor),
        cursor: SessionHistoryPage(
          items: [resultFixture(id: 'fixture-second')],
        ),
      };
      await h.open(tester, history: true);
      await h.tap(tester, h.l10n.historyMore);
      expect(h.repository.after.last, cursor);
      expect(find.byType(SessionHistoryTile), findsOneWidget);
      expect(find.byType(SessionResultSummary), findsNothing);
      expect(find.byType(Card), findsNothing);
      await h.tap(tester, h.l10n.reviewPrevious);
      expect(h.repository.after.last, isNull);
    },
  );

  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language result and clear confirmation fit 320px at 200 percent',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final h = ResultsHarness();
        await h.open(tester, language: language, scale: 2);
        await tester.scrollUntilVisible(find.text(h.l10n.homeHistory), 200);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await h.open(tester, language: language, scale: 2, history: true);
        await h.tap(tester, h.l10n.historyClear);
        expect(find.text(h.l10n.historyClearBody), findsOneWidget);
        await h.tap(tester, h.l10n.commonCancel);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('$mode result matches the reviewed design', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = ResultsHarness();
      h.repository.items
        ..clear()
        ..add(
          resultFixture(
            status: CleaningSessionStatus.completed,
            total: 8,
            unreviewed: 0,
            success: 6,
            cancelled: 0,
            failed: 0,
            unknown: 0,
            notRequested: 0,
          ),
        );
      await h.open(tester, mode: mode);
      await expectLater(
        find.byType(ResultScreen),
        matchesGoldenFile('goldens/result_${mode.name}.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('populated chronological history matches the reviewed design', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = ResultsHarness();
    h.repository.items.add(
      resultFixture(
        id: 'fixture-older',
        status: CleaningSessionStatus.completed,
        updatedAt: DateTime.utc(2026, 12, 9),
        total: 8,
        unreviewed: 0,
        success: 6,
        cancelled: 0,
        failed: 0,
        unknown: 0,
        notRequested: 0,
      ),
    );
    await h.open(tester, history: true);
    await expectLater(
      find.byType(HistoryScreen),
      matchesGoldenFile('goldens/history_light.png'),
    );
    expect(tester.takeException(), isNull);
  });
}

SessionResult resultFixture({
  String id = 'fixture-private-session',
  CleaningSessionStatus status = CleaningSessionStatus.partial,
  DateTime? updatedAt,
  int success = 2,
  int cancelled = 1,
  int failed = 1,
  int unknown = 1,
  int notRequested = 1,
  int total = 10,
  int unreviewed = 2,
  bool journalUnrecognized = false,
}) => SessionResult(
  sessionId: id,
  status: status,
  createdAt: DateTime.utc(2026, 12, 9),
  updatedAt: updatedAt ?? DateTime.utc(2026, 12, 10),
  total: total,
  kept: 2,
  candidates: 6,
  unreviewed: unreviewed,
  success: success,
  cancelled: cancelled,
  failed: failed,
  unknown: unknown,
  notRequested: notRequested,
  knownBytes: 1234,
  unknownSizes: 1,
  hasOperations: true,
  journalUnrecognized: journalUnrecognized,
);

class ResultsHarness {
  ResultsHarness({this.blocked = false});
  final bool blocked;
  final repository = ControlledResultsRepository();
  final opened = <String>[];
  late GalleryLocalizations l10n;

  Future<void> open(
    WidgetTester tester, {
    bool history = false,
    String language = 'en',
    double scale = 1,
    ThemeMode mode = ThemeMode.light,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final container = ProviderContainer(
      overrides: [
        sessionResultsRepositoryProvider.overrideWithValue(repository),
        trashRecoveryControllerProvider.overrideWith(
          () => QuietRecovery(blocked),
        ),
        galleryPermissionGatewayProvider.overrideWith(
          (ref) => throw StateError('Result must not check photo permission'),
        ),
        galleryRepositoryProvider.overrideWith(
          (ref) => throw StateError('Result must not read gallery'),
        ),
        trashGatewayProvider.overrideWith(
          (ref) => throw StateError('Result must not invoke native trash'),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: GalleryTheme.light,
          darkTheme: GalleryTheme.dark,
          themeMode: mode,
          locale: Locale(language),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              l10n = GalleryLocalizations.of(context);
              return history
                  ? HistoryScreen(onBack: () {}, onOpenResult: opened.add)
                  : ResultScreen(
                      sessionId: 'fixture-private-session',
                      onHome: () {},
                      onHistory: () {},
                    );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    if (find.text(label).evaluate().isEmpty) {
      await tester.scrollUntilVisible(find.text(label), 200);
    }
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }
}

class QuietRecovery extends TrashRecoveryController {
  QuietRecovery(this.blocked);
  final bool blocked;
  @override
  TrashRecoveryState build() =>
      TrashRecoveryState(checked: true, blocked: blocked);
  @override
  Future<void> check() async {}
}

class ControlledResultsRepository implements SessionResultsRepository {
  final items = <SessionResult>[resultFixture()];
  int detailCalls = 0, clearCalls = 0;
  bool failDetail = false;
  bool failHistory = false;
  final after = <SessionHistoryCursor?>[];
  Map<SessionHistoryCursor?, SessionHistoryPage>? pages;
  Future<Result<int>> Function()? onClear;
  @override
  Future<Result<SessionResult?>> detail(String sessionId) async {
    detailCalls++;
    return failDetail
        ? const Failed(Failure.storageUnavailable)
        : Success(
            items.where((item) => item.sessionId == sessionId).firstOrNull,
          );
  }

  @override
  Future<Result<SessionHistoryPage>> history({
    SessionHistoryCursor? after,
    int limit = 20,
  }) async {
    this.after.add(after);
    if (failHistory) return const Failed(Failure.storageUnavailable);
    return Success(pages?[after] ?? SessionHistoryPage(items: items));
  }

  @override
  Future<Result<int>> clear() async {
    clearCalls++;
    final result =
        await (onClear?.call() ?? Future.value(Success(items.length)));
    if (result is Success<int>) items.clear();
    return result;
  }
}
