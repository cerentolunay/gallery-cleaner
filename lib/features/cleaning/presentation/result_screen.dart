import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../domain/session_results_repository.dart';
import '../session_results_providers.dart';
import 'widgets/session_result_status.dart';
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
                if (result.isLoading)
                  Center(
                    child: GalleryLoadingIndicator(label: l10n.commonLoading),
                  )
                else if (result.hasError || summary == null)
                  GalleryStateView(
                    title: l10n.resultLoadError,
                    icon: Icons.error_outline_rounded,
                    compact: true,
                    actionLabel: l10n.commonRetry,
                    onAction: () =>
                        ref.invalidate(sessionResultProvider(sessionId)),
                  )
                else
                  SessionResultSummary(result: summary),
                SizedBox(height: GalleryLayout.gap),
                Text(
                  l10n.sessionReadOnly,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: GalleryPalette.of(context)['muted'],
                  ),
                ),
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
    final status = sessionResultStatus(result, l10n);
    final colors = GalleryPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: GalleryLayout.gap),
        Center(
          child: ExcludeSemantics(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colors[status.background],
                shape: BoxShape.circle,
              ),
              child: Icon(
                status.icon,
                size: 40,
                color: colors[status.foreground],
              ),
            ),
          ),
        ),
        SizedBox(height: GalleryLayout.gap),
        Text(
          status.label,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall,
        ),
        SizedBox(height: GalleryLayout.controlGap),
        Text(
          l10n.historySessionDate(result.updatedAt.toLocal()),
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(color: colors['muted']),
        ),
        SizedBox(height: GalleryLayout.gap),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors['surface'],
            borderRadius: BorderRadius.circular(GalleryLayout.cardRadius),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: GalleryLayout.inset),
            child: Column(
              children: [
                Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: l10n.resultDecisionCounts(
                    result.total,
                    result.processed,
                    result.kept,
                    result.candidates,
                    result.unreviewed,
                  ),
                  child: Column(
                    children: [
                      _ResultMetric(
                        label: l10n.resultTotal,
                        value: result.total,
                      ),
                      _ResultMetric(
                        label: l10n.resultInspected,
                        value: result.processed,
                      ),
                      _ResultMetric(label: l10n.resultKept, value: result.kept),
                      _ResultMetric(
                        label: l10n.resultCandidates,
                        value: result.candidates,
                      ),
                      _ResultMetric(
                        label: l10n.resultUnreviewed,
                        value: result.unreviewed,
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: l10n.trashCounts(
                    result.success,
                    result.cancelled,
                    result.failed,
                    result.unknown,
                    result.notRequested,
                  ),
                  child: Column(
                    children: [
                      _ResultMetric(
                        label: l10n.resultVerifiedTrash,
                        value: result.success,
                        color: colors['onKeep'],
                      ),
                      _ResultMetric(
                        label: l10n.resultCancelled,
                        value: result.cancelled,
                      ),
                      _ResultMetric(
                        label: l10n.resultFailed,
                        value: result.failed,
                        color: result.failed > 0 ? colors['onError'] : null,
                      ),
                      _ResultMetric(
                        label: l10n.resultUnknown,
                        value: result.unknown,
                        color: result.unknown > 0 ? colors['onWarning'] : null,
                      ),
                      _ResultMetric(
                        label: l10n.resultNotRequested,
                        value: result.notRequested,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: GalleryLayout.gap),
        Text(l10n.resultPotentialSize, style: textTheme.titleMedium),
        SizedBox(height: GalleryLayout.controlGap),
        Text(
          l10n.resultPotentialBytes(result.knownBytes, result.unknownSizes),
          style: textTheme.bodyMedium,
        ),
        SizedBox(height: GalleryLayout.controlGap),
        Text(
          l10n.resultPotentialHelp,
          style: textTheme.bodySmall?.copyWith(color: colors['muted']),
        ),
        if (!result.hasOperations) ...[
          SizedBox(height: GalleryLayout.gap),
          GalleryNotice(message: l10n.resultNoOperation),
        ],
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

class _ResultMetric extends StatelessWidget {
  const _ResultMetric({required this.label, required this.value, this.color});
  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: GalleryLayout.controlGap / 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        SizedBox(width: GalleryLayout.gap),
        Text(
          MaterialLocalizations.of(context).formatDecimal(value),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
        ),
      ],
    ),
  );
}
