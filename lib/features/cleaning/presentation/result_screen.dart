import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_results_repository.dart';
import '../session_results_providers.dart';
import 'widgets/trash_recovery_panel.dart';

class ResultScreen extends ConsumerWidget {
  const ResultScreen({
    required this.sessionId,
    required this.onHome,
    required this.onHistory,
    super.key,
  });
  final String sessionId;
  final VoidCallback onHome, onHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final result = ref.watch(sessionResultProvider(sessionId));
    final summary = result.asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.resultTitle),
        leading: BackButton(onPressed: onHome),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: EdgeInsets.all(GalleryLayout.inset),
              children: [
                const TrashRecoveryPanel(),
                Text(l10n.sessionReadOnly),
                SizedBox(height: GalleryLayout.gap),
                if (result.isLoading)
                  Center(
                    child: GalleryLoadingIndicator(label: l10n.commonLoading),
                  )
                else if (result.hasError || summary == null) ...[
                  GalleryNotice(
                    message: l10n.resultLoadError,
                    kind: GalleryNoticeKind.error,
                  ),
                  SizedBox(height: GalleryLayout.controlGap),
                  GalleryAction(
                    label: l10n.commonRetry,
                    onPressed: () =>
                        ref.invalidate(sessionResultProvider(sessionId)),
                  ),
                ] else
                  SessionResultSummary(result: summary),
                SizedBox(height: GalleryLayout.gap),
                GalleryAction(label: l10n.goHome, onPressed: onHome),
                SizedBox(height: GalleryLayout.controlGap),
                GalleryAction(
                  label: l10n.homeHistory,
                  kind: GalleryActionKind.secondary,
                  onPressed: onHistory,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Displays persisted metadata. No images, identifiers, native calls or implied
/// storage gains appear in this read-only presentation.
class SessionResultSummary extends StatelessWidget {
  const SessionResultSummary({required this.result, super.key});
  final SessionResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final status = switch (result.status) {
      CleaningSessionStatus.completed => l10n.resultCompleted,
      CleaningSessionStatus.partial => l10n.resultPartial,
      CleaningSessionStatus.executing => l10n.resultExecuting,
      CleaningSessionStatus.recoveryRequired => l10n.resultRecoveryRequired,
      _ => l10n.sessionReadOnly,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GalleryNotice(
          message: status,
          kind:
              result.status == CleaningSessionStatus.recoveryRequired ||
                  result.unknown > 0
              ? GalleryNoticeKind.unknown
              : GalleryNoticeKind.info,
        ),
        SizedBox(height: GalleryLayout.controlGap),
        Text(l10n.historySessionDate(result.updatedAt.toLocal())),
        SizedBox(height: GalleryLayout.controlGap),
        Text(
          l10n.resultDecisionCounts(
            result.total,
            result.processed,
            result.kept,
            result.candidates,
            result.unreviewed,
          ),
        ),
        SizedBox(height: GalleryLayout.controlGap),
        Text(
          l10n.trashCounts(
            result.success,
            result.cancelled,
            result.failed,
            result.unknown,
            result.notRequested,
          ),
        ),
        if (!result.hasOperations) ...[
          SizedBox(height: GalleryLayout.controlGap),
          Text(l10n.resultNoOperation),
        ],
        SizedBox(height: GalleryLayout.controlGap),
        Text(l10n.resultPotentialBytes(result.knownBytes, result.unknownSizes)),
        SizedBox(height: GalleryLayout.controlGap),
        Text(l10n.resultPotentialHelp),
        if (result.journalUnrecognized) ...[
          SizedBox(height: GalleryLayout.controlGap),
          GalleryNotice(
            message: l10n.resultJournalUnrecognized,
            kind: GalleryNoticeKind.unknown,
          ),
        ],
      ],
    );
  }
}
