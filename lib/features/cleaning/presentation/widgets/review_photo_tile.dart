import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/gallery_localizations.dart';
import '../../../../shared/widgets/gallery_components.dart';
import '../../../gallery/application/gallery_read_scope.dart';
import '../../../gallery/application/gallery_thumbnail_provider.dart';
import '../../../gallery/gallery_permission_providers.dart';
import '../../application/review_controller.dart';
import '../../domain/review_repository.dart';
import 'photo_file_size.dart';

class ReviewPhotoTile extends ConsumerWidget {
  const ReviewPhotoTile({
    required this.item,
    required this.enabled,
    required this.onRemove,
    super.key,
  });
  final ReviewItem item;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = GalleryLocalizations.of(context);
    final colors = GalleryPalette.of(context);
    final fresh = ref.watch(reviewMediaProvider(item.media.id));
    final media = fresh.asData?.value;
    final request = (id: item.media.id, size: 192);
    final preview = ref.watch(sizedGalleryThumbnailProvider(request));
    final missing = fresh.hasError || (!fresh.isLoading && media == null);
    final unavailable =
        preview.hasError ||
        (!preview.isLoading && preview.asData?.value == null);
    final actionStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      minimumSize: Size.square(GalleryLayout.minTap),
    );
    void retry() {
      ref.invalidate(reviewMediaProvider(item.media.id));
      ref.read(thumbnailLoaderProvider).evictCached(request);
      ref.invalidate(sizedGalleryThumbnailProvider(request));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          selected: true,
          label: l.reviewPhoto(item.ordinal + 1),
          child: Material(
            color: colors['surfaceAlt'],
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('review-preview-${item.ordinal}'),
              onTap: !enabled || media == null
                  ? null
                  : () {
                      final revision = ref
                          .read(galleryPermissionProvider)
                          .revision;
                      final scope = ref.read(galleryReadScopeProvider);
                      showDialog<void>(
                        context: context,
                        animationStyle: MediaQuery.disableAnimationsOf(context)
                            ? AnimationStyle.noAnimation
                            : null,
                        builder: (_) => _ReviewPhotoPreview(
                          item: item,
                          accessRevision: revision,
                          scope: scope,
                        ),
                      );
                    },
              child: Tooltip(
                message: l.reviewPhotoDetails,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (fresh.isLoading || preview.isLoading)
                        Center(
                          child: GalleryLoadingIndicator(label: l.swipeLoading),
                        )
                      else if (missing || unavailable)
                        Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: colors['muted'],
                          ),
                        )
                      else
                        Image.memory(
                          preview.asData!.value!,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => Center(
                            child: IconButton(
                              tooltip: l.commonRetry,
                              onPressed: enabled ? retry : null,
                              icon: const Icon(Icons.refresh),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors['primary'],
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.check,
                              size: 16,
                              color: colors['onPrimary'],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l.reviewPhoto(item.ordinal + 1),
          style: Theme.of(context).textTheme.labelMedium,
        ),
        if (missing)
          Text(l.reviewMissing, style: Theme.of(context).textTheme.bodySmall)
        else if (media != null && media.isFavorite != false)
          Text(
            l.reviewProtected,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors['onWarning']),
          ),
        if (missing || unavailable) ...[
          TextButton(
            style: actionStyle,
            onPressed: enabled ? retry : null,
            child: Text(l.commonRetry),
          ),
          SizedBox(height: GalleryLayout.controlGap),
        ],
        TextButton(
          style: actionStyle,
          onPressed: enabled ? onRemove : null,
          child: Text(l.reviewRemove, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// Inspection uses the same bounded thumbnail port and never starts a write.
class _ReviewPhotoPreview extends ConsumerWidget {
  const _ReviewPhotoPreview({
    required this.item,
    required this.accessRevision,
    required this.scope,
  });
  final ReviewItem item;
  final int accessRevision;
  final Object scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final currentScope = ref.watch(galleryReadScopeProvider);
    final current =
        access.canRead &&
        access.revision == accessRevision &&
        identical(scope, currentScope);
    final fresh = current
        ? ref.watch(reviewMediaProvider(item.media.id))
        : null;
    final media = fresh?.asData?.value;
    final request = (
      id: item.media.id,
      size: galleryThumbnailSize(
        MediaQuery.sizeOf(context).width.clamp(1.0, 608.0),
        MediaQuery.devicePixelRatioOf(context),
      ),
    );
    final preview = current
        ? ref.watch(sizedGalleryThumbnailProvider(request))
        : null;
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l.commonBack,
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
          title: Text(l.reviewPhoto(item.ordinal + 1)),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: !current
                    ? Center(child: Text(l.homeAccessLost))
                    : fresh!.isLoading || preview!.isLoading
                    ? Center(
                        child: GalleryLoadingIndicator(label: l.swipeLoading),
                      )
                    : media == null
                    ? Center(child: Text(l.reviewMissing))
                    : preview.hasError || preview.asData?.value == null
                    ? Center(child: Text(l.reviewPreviewError))
                    : InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Center(
                          child: Image.memory(
                            preview.asData!.value!,
                            fit: BoxFit.contain,
                            semanticLabel: l.photoPreviewLabel,
                            errorBuilder: (_, _, _) =>
                                Text(l.reviewPreviewError),
                          ),
                        ),
                      ),
              ),
              if (current && media != null)
                Padding(
                  padding: EdgeInsets.all(GalleryLayout.inset),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (media.capturedAt != null)
                        Text(l.photoCaptureDate(media.capturedAt!.toLocal())),
                      if (media.bytes != null)
                        Text(
                          l.photoSizeEstimate(
                            photoFileSize(media.bytes!, l.localeName),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
