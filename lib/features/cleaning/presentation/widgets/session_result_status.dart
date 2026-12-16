import 'package:flutter/material.dart';

import '../../../../l10n/gallery_localizations.dart';
import '../../domain/cleaning_session.dart';
import '../../domain/session_results_repository.dart';

/// A presentation of persisted evidence, never a claim about freed storage.
({String label, IconData icon, String background, String foreground})
sessionResultStatus(SessionResult result, GalleryLocalizations l10n) {
  if (result.unknown > 0 ||
      result.journalUnrecognized ||
      result.status == CleaningSessionStatus.recoveryRequired) {
    return (
      label: l10n.resultRecoveryRequired,
      icon: Icons.help_outline_rounded,
      background: 'warning',
      foreground: 'onWarning',
    );
  }
  if (result.status == CleaningSessionStatus.executing) {
    return (
      label: l10n.resultExecuting,
      icon: Icons.hourglass_empty_rounded,
      background: 'primaryContainer',
      foreground: 'primary',
    );
  }
  if (result.cancelled > 0 && result.success == 0 && result.failed == 0) {
    return (
      label: l10n.resultCancelledTitle,
      icon: Icons.close_rounded,
      background: 'surfaceAlt',
      foreground: 'muted',
    );
  }
  if (result.status == CleaningSessionStatus.partial ||
      result.failed > 0 ||
      result.cancelled > 0 ||
      result.notRequested > 0) {
    return (
      label: l10n.resultPartial,
      icon: Icons.remove_circle_outline_rounded,
      background: 'warning',
      foreground: 'onWarning',
    );
  }
  if (result.status == CleaningSessionStatus.completed) {
    return (
      label: l10n.resultCompleted,
      icon: Icons.check_rounded,
      background: 'keep',
      foreground: 'onKeep',
    );
  }
  return (
    label: l10n.sessionReadOnly,
    icon: Icons.receipt_long_outlined,
    background: 'primaryContainer',
    foreground: 'primary',
  );
}
