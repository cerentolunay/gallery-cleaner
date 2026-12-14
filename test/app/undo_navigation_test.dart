import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';

import '../features/cleaning/support/controlled_undo_repository.dart';
import '../features/cleaning/undo_controller_test.dart' show undoFixtureTarget;
import '../features/gallery/support/fake_gallery_permission_gateway.dart';
import 'support/navigation_harness.dart';

void main() {
  testWidgets('toolbar undo locks Home while a decision is being restored', (
    tester,
  ) async {
    final h = NavigationHarness();
    final undo = ControlledUndoRepository();
    final pending = Completer<Result<UndoReceipt>>();
    undo.onUndo = (_) => pending.future;
    h.repository.sessions['fixture-session'] = session(
      'fixture-session',
      CleaningSessionStatus.active,
    );
    await h.open(
      tester,
      initial: '/session/fixture-session',
      undoRepository: undo,
      undoTarget: undoFixtureTarget(),
    );
    expect(h.path, '/session/fixture-session');
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(undo.commands.length, 1);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.home_outlined),
          )
          .onPressed,
      isNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(h.path, '/session/fixture-session');
    h.repository.sessions['fixture-session'] = session(
      'fixture-session',
      CleaningSessionStatus.active,
    );
    final command = undo.commands.single;
    pending.complete(
      Success(
        UndoReceipt(
          eventId: command.eventId,
          targetEventId: command.targetEventId,
          sequence: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(h.path, '/session/fixture-session');
    expect(h.repository.forbiddenCalls, 0);
  });

  testWidgets('permission loss during toolbar undo cannot navigate to photo', (
    tester,
  ) async {
    final h = NavigationHarness();
    final undo = ControlledUndoRepository();
    final pending = Completer<Result<UndoReceipt>>();
    undo.onUndo = (_) => pending.future;
    h.repository.sessions['fixture-session'] = session(
      'fixture-session',
      CleaningSessionStatus.active,
    );
    await h.open(
      tester,
      initial: '/session/fixture-session',
      undoRepository: undo,
      undoTarget: undoFixtureTarget(),
    );
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    h.permissions.access = accessFor(PermissionState.denied);
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
    final command = undo.commands.single;
    pending.complete(
      Success(
        UndoReceipt(
          eventId: command.eventId,
          targetEventId: command.targetEventId,
          sequence: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
    expect(h.repository.forbiddenCalls, 0);
  });
}
