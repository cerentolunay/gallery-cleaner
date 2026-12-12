import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/gallery_localizations.dart';
import '../../../../shared/widgets/gallery_components.dart';
import '../../trash_recovery_providers.dart';

/// Offers a read-only status check. It never repeats a system trash request.
class TrashRecoveryPanel extends ConsumerWidget {
  const TrashRecoveryPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recovery = ref.watch(trashRecoveryControllerProvider);
    if (!recovery.busy && (!recovery.checked || !recovery.blocked)) {
      return const SizedBox.shrink();
    }
    final l10n = GalleryLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (recovery.busy) ...[
          Center(child: GalleryLoadingIndicator(label: l10n.recoveryChecking)),
          SizedBox(height: GalleryLayout.controlGap),
          GalleryNotice(message: l10n.recoveryChecking, announce: true),
        ] else ...[
          GalleryNotice(
            message: l10n.recoveryPending,
            kind: GalleryNoticeKind.unknown,
            announce: true,
          ),
          if (recovery.failure != null) ...[
            SizedBox(height: GalleryLayout.controlGap),
            GalleryNotice(
              message: l10n.recoveryCheckFailed,
              kind: GalleryNoticeKind.error,
              announce: true,
            ),
          ],
          SizedBox(height: GalleryLayout.controlGap),
          GalleryAction(
            label: l10n.recoveryCheckStatus,
            kind: GalleryActionKind.secondary,
            onPressed: () =>
                ref.read(trashRecoveryControllerProvider.notifier).check(),
          ),
        ],
      ],
    );
  }
}
