import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/gallery_localizations.dart';
import '../../../../shared/widgets/gallery_components.dart';
import '../../../gallery/gallery_permission_providers.dart';
import '../../domain/cleaning_session.dart';
import '../../domain/resume_repository.dart';
import '../../resume_providers.dart';
import '../../trash_recovery_providers.dart';

/// Bounded metadata cards. Only a user's Resume press starts validation; page
/// reads never resume sessions or retain photo previews.
class SavedSessionsSection extends ConsumerStatefulWidget {
  const SavedSessionsSection({
    required this.onResume,
    this.excludeId,
    this.disabled = false,
    super.key,
  });
  final ValueChanged<String> onResume;
  final String? excludeId;
  final bool disabled;

  @override
  ConsumerState<SavedSessionsSection> createState() =>
      _SavedSessionsSectionState();
}

class _SavedSessionsSectionState extends ConsumerState<SavedSessionsSection> {
  ResumeCursor? _cursor;
  final _previous = <ResumeCursor?>[];

  @override
  Widget build(BuildContext context) {
    ref.listen(galleryPermissionProvider, (before, after) {
      if (before?.revision != after.revision && mounted) {
        setState(() {
          _cursor = null;
          _previous.clear();
        });
      }
    });
    final access = ref.watch(galleryPermissionProvider);
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final state = ref.watch(savedSessionsPageProvider(_cursor));
    if (!access.canRead) return const SizedBox.shrink();
    final l10n = GalleryLocalizations.of(context);
    final blocked = widget.disabled || recovery.busy || recovery.blocked;
    final children = <Widget>[
      Text(
        l10n.savedSessionsTitle,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ];
    if (state.isLoading) {
      children.add(GalleryLoadingIndicator(label: l10n.homeLoading));
    } else if (state.hasError) {
      children.addAll([
        GalleryNotice(
          message: l10n.savedSessionsLoadError,
          kind: GalleryNoticeKind.error,
        ),
        GalleryAction(
          label: l10n.commonRetry,
          kind: GalleryActionKind.secondary,
          onPressed: () => ref.invalidate(savedSessionsPageProvider(_cursor)),
        ),
      ]);
    } else {
      final page = state.asData?.value;
      final positions =
          page?.items
              .where((item) => item.session.id != widget.excludeId)
              .toList(growable: false) ??
          [];
      if (positions.isEmpty) children.add(Text(l10n.savedSessionsEmpty));
      for (final position in positions) {
        final session = position.session;
        final ordinal = position.ordinal;
        final label = ordinal == null
            ? l10n.homePositionUnknown
            : l10n.savedSessionLabel(ordinal + 1, position.total);
        children.add(
          GallerySessionCard(
            title: switch (session.status) {
              CleaningSessionStatus.active => l10n.homeActive,
              CleaningSessionStatus.paused => l10n.homePaused,
              _ => l10n.homeReview,
            },
            description: [
              session.filter.albumId == null
                  ? l10n.filterAllPhotos
                  : l10n.homeSelectedAlbum,
              l10n.homePhotoCount(position.total),
              label,
              l10n.homeSaved,
            ].join('\n'),
            actionLabel: l10n.savedSessionsResume,
            onPressed: blocked ? null : () => widget.onResume(session.id),
          ),
        );
      }
      if (page?.nextCursor case final next?) {
        children.add(
          GalleryAction(
            label: l10n.savedSessionsMore,
            kind: GalleryActionKind.secondary,
            onPressed: widget.disabled
                ? null
                : () => setState(() {
                    _previous.add(_cursor);
                    _cursor = next;
                  }),
          ),
        );
      }
    }
    if (_previous.isNotEmpty) {
      children.add(
        GalleryAction(
          label: l10n.savedSessionsPrevious,
          kind: GalleryActionKind.secondary,
          onPressed: widget.disabled || state.isLoading
              ? null
              : () => setState(() => _cursor = _previous.removeLast()),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: GalleryLayout.gap),
          children[i],
        ],
      ],
    );
  }
}
