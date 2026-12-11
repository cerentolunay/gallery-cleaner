import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/database_connection.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android product v1 rejects duplicates and preserves commits',
    (tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        final run = DateTime.now().microsecondsSinceEpoch;
        final session = 'eng13-synthetic-session-$run';
        final media = 'eng13-synthetic-media-$run';
        final event = 'eng13-synthetic-event-$run';
        final now = DateTime.now().toUtc().millisecondsSinceEpoch;
        try {
          final first = AppDatabase(openAppDatabaseConnection());
          try {
            await first.customStatement(
              'INSERT INTO media_ref '
              '(id,platform,native_id,last_seen_at) VALUES (?, ?, ?, ?)',
              [media, 'android', 'eng13-synthetic-native-$run', now],
            );
            await first.customStatement(
              'INSERT INTO cleaning_session '
              '(id,status,filter_json,created_at,updated_at) VALUES (?, ?, ?, ?, ?)',
              [session, 'active', '{}', now, now],
            );
            await first.customStatement(
              'INSERT INTO session_item '
              '(session_id,media_id,ordinal) VALUES (?, ?, ?)',
              [session, media, 0],
            );
            await first.customStatement(
              'UPDATE session_item SET decision=NULL WHERE session_id=? AND media_id=?',
              [session, media],
            );
            await first.customStatement(
              'UPDATE cleaning_session SET cursor=0,revision=0 WHERE id=?',
              [session],
            );
            const sequence = 0;
            Future<void> insertEvent({int? position}) => first.customStatement(
              'INSERT INTO decision_event '
              '(event_id,session_id,media_id,new_decision,sequence,created_at) '
              'VALUES (?, ?, ?, ?, ?, ?)',
              [event, session, media, 'keep', position ?? sequence, now],
            );
            Future<void> updateDecision() async {
              await first.customStatement(
                'UPDATE session_item SET decision=? WHERE session_id=? AND media_id=?',
                ['keep', session, media],
              );
              await first.customStatement(
                'UPDATE cleaning_session SET cursor=1,revision=1 WHERE id=?',
                [session],
              );
            }

            await expectLater(
              first.transaction(() async {
                await insertEvent();
                await updateDecision();
                await insertEvent(position: sequence + 1);
              }),
              throwsA(
                isA<DriftRemoteException>().having(
                  (error) => error.remoteCause,
                  'remote SQLite cause',
                  isA<SqliteException>().having(
                    (error) => error.extendedResultCode,
                    'duplicate event primary key code',
                    1555,
                  ),
                ),
              ),
            );
            final rolledBack = await first
                .customSelect(
                  'SELECT cursor,revision,decision FROM cleaning_session '
                  'JOIN session_item ON session_id=id '
                  'WHERE id=?',
                  variables: [Variable.withString(session)],
                )
                .getSingle();
            expect(rolledBack.read<int>('cursor'), 0);
            expect(rolledBack.read<int>('revision'), 0);
            expect(rolledBack.readNullable<String>('decision'), isNull);
            await first.transaction(() async {
              await insertEvent();
              await updateDecision();
            });
          } finally {
            await first.close();
          }

          final reopened = AppDatabase(openAppDatabaseConnection());
          try {
            final row = await reopened
                .customSelect(
                  'SELECT cursor,revision,decision FROM cleaning_session '
                  'JOIN session_item ON session_id=id '
                  'WHERE id=?',
                  variables: [Variable.withString(session)],
                )
                .getSingle();
            expect(row.read<int>('cursor'), 1);
            expect(row.read<int>('revision'), 1);
            expect(row.read<String>('decision'), 'keep');
            final committed = await (reopened.select(
              reopened.decisionEvents,
            )..where((table) => table.eventId.equals(event))).getSingle();
            expect(committed.newDecision, 'keep');
            expect(committed.createdAt.isUtc, isTrue);
            expect(committed.createdAt.millisecondsSinceEpoch, now);
            expect(
              (await reopened.customSelect('PRAGMA foreign_keys').getSingle())
                  .read<int>('foreign_keys'),
              1,
            );
            expect(
              await reopened.customSelect('PRAGMA foreign_key_check').get(),
              isEmpty,
            );
            expect(
              (await reopened
                      .customSelect(
                        "SELECT COUNT(*) AS count FROM sqlite_master "
                        "WHERE type='table' AND name NOT LIKE 'sqlite_%'",
                      )
                      .getSingle())
                  .read<int>('count'),
              7,
            );
            binding.reportData = {
              'schemaVersion': 1,
              'tables': 7,
              'duplicateRejected': true,
              'rollbackVerified': true,
              'reopened': true,
              'foreignKeys': true,
            };
          } finally {
            await reopened.close();
          }
        } finally {
          // Remove only this run's generated DB fixture rows, never media files.
          final cleanup = AppDatabase(openAppDatabaseConnection());
          try {
            await cleanup.transaction(() async {
              await cleanup.customStatement(
                'DELETE FROM decision_event WHERE event_id=?',
                [event],
              );
              await cleanup.customStatement(
                'DELETE FROM session_item WHERE session_id=? AND media_id=?',
                [session, media],
              );
              await cleanup.customStatement(
                'DELETE FROM cleaning_session WHERE id=?',
                [session],
              );
              await cleanup.customStatement(
                'DELETE FROM media_ref WHERE id=?',
                [media],
              );
            });
            for (final (sql, identity) in [
              (
                'SELECT COUNT(*) AS count FROM decision_event WHERE event_id=?',
                event,
              ),
              (
                'SELECT COUNT(*) AS count FROM cleaning_session WHERE id=?',
                session,
              ),
              ('SELECT COUNT(*) AS count FROM media_ref WHERE id=?', media),
            ]) {
              final count = await cleanup
                  .customSelect(sql, variables: [Variable.withString(identity)])
                  .getSingle();
              expect(count.read<int>('count'), 0);
            }
            binding.reportData = {
              ...?binding.reportData,
              'fixtureCleaned': true,
            };
          } finally {
            await cleanup.close();
          }
        }
      });
    },
    skip: !Platform.isAndroid,
  );
}
