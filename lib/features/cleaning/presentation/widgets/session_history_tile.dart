import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/gallery_localizations.dart';
import '../../domain/session_results_repository.dart';
import 'session_result_status.dart';

/// A compact chronological entry; opening it only reads the saved summary.
class SessionHistoryTile extends StatelessWidget {
  const SessionHistoryTile({
    required this.result,
    required this.onOpen,
    super.key,
  });
  final SessionResult result;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final colors = GalleryPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final status = sessionResultStatus(result, l10n);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: GalleryLayout.gap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors[status.background],
                borderRadius: BorderRadius.circular(
                  GalleryLayout.controlRadius,
                ),
              ),
              child: Icon(status.icon, color: colors[status.foreground]),
            ),
          ),
          SizedBox(width: GalleryLayout.controlGap + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.historySessionDate(result.updatedAt.toLocal()),
                  style: textTheme.titleMedium,
                ),
                SizedBox(height: GalleryLayout.controlGap),
                Text(status.label, style: textTheme.bodyMedium),
                SizedBox(height: GalleryLayout.controlGap),
                Text(
                  l10n.historyReviewed(result.processed),
                  style: textTheme.bodySmall?.copyWith(color: colors['muted']),
                ),
                SizedBox(height: GalleryLayout.controlGap),
                TextButton.icon(
                  onPressed: onOpen,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded),
                  label: Text(l10n.homeViewSession),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
