import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../../cleaning/application/session_preparation.dart';
import '../../cleaning/domain/cleaning_session.dart';
import '../application/gallery_albums_provider.dart';
import '../application/gallery_read_scope.dart';
import '../application/gallery_thumbnail_provider.dart';
import '../application/paged_gallery_controller.dart';
import '../../../core/result.dart';
import '../domain/gallery_filter.dart';
import '../domain/media_id.dart';
import '../domain/media_ref.dart';
import '../domain/permission_state.dart';
import '../gallery_permission_providers.dart';

enum _DateMode { all, month, range }

typedef _AlbumChoice = ({String? id});

/// FIL preview and atomic snapshot preparation (ENG-14).
class FilterScreen extends ConsumerStatefulWidget {
  const FilterScreen({required this.onBack, this.onSessionStarted, super.key});
  final VoidCallback onBack;
  final ValueChanged<CleaningSession>? onSessionStarted;

  @override
  ConsumerState<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends ConsumerState<FilterScreen> {
  String? _deliveredSession;
  bool _leaving = false;
  SessionPreparation? _preparation;

  @override
  void dispose() {
    _preparation?.cancel();
    super.dispose();
  }

  void _created(CleaningSession session) {
    if (!mounted || _deliveredSession == session.id) return;
    if (!ref.read(galleryPermissionProvider).canRead) return;
    _deliveredSession = session.id;
    widget.onSessionStarted?.call(session);
  }

  Future<void> _start(GalleryFilter filter) async {
    final preparation = ref.read(sessionPreparationProvider.notifier);
    _preparation = preparation;
    final session = await preparation.start(filter);
    if (session != null) _created(session);
  }

  Future<void> _back() async {
    if (_leaving) return;
    _leaving = true;
    try {
      final session = await ref
          .read(sessionPreparationProvider.notifier)
          .cancelAndWait();
      if (!mounted) return;
      if (session != null) {
        _created(session);
      } else {
        widget.onBack();
      }
    } finally {
      _leaving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(galleryPermissionProvider);
    final preparation = ref.watch(sessionPreparationProvider);
    final l10n = GalleryLocalizations.of(context);
    return PopScope(
      canPop: !preparation.busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && preparation.busy) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.filterTitle),
          leading: BackButton(onPressed: _back),
        ),
        body: SafeArea(
          child: !access.canRead
              ? Padding(
                  padding: EdgeInsets.all(GalleryLayout.inset),
                  child: GalleryNotice(message: l10n.permissionRevoked),
                )
              : _FilterBody(
                  key: ValueKey(access.revision),
                  onBack: _back,
                  onStart: _start,
                  preparation: preparation,
                ),
        ),
      ),
    );
  }
}

class _FilterBody extends ConsumerStatefulWidget {
  const _FilterBody({
    required this.onBack,
    required this.onStart,
    required this.preparation,
    super.key,
  });
  final VoidCallback onBack;
  final ValueChanged<GalleryFilter> onStart;
  final SessionPreparationState preparation;
  @override
  ConsumerState<_FilterBody> createState() => _FilterBodyState();
}

class _FilterBodyState extends ConsumerState<_FilterBody> {
  static const _columns = 5;

  final _scroll = ScrollController();
  final _center = GlobalKey();
  MediaId? _anchor;
  Object? _anchorScope;
  int _readGeneration = 0;
  String? _albumId;
  _DateMode _mode = _DateMode.all;
  int _month = DateTime.now().month;
  int _year = DateTime.now().year;
  DateTimeRange? _range;
  GalleryFilter? _applied;
  int _pickerGeneration = 0;

  void _change(VoidCallback edit) => setState(() {
    _pickerGeneration++;
    _readGeneration++;
    _anchor = null;
    _anchorScope = null;
    edit();
    // Stop watching the old family immediately, including its thumbnails.
    _applied = null;
  });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reload(GalleryFilter filter) {
    setState(() {
      _readGeneration++;
      _anchor = null;
      _anchorScope = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    ref.invalidate(pagedGalleryProvider(filter));
  }

  Future<void> _loadMore(GalleryFilter filter) async {
    final provider = pagedGalleryProvider(filter);
    final before = ref.read(provider).asData?.value;
    if (before == null || before.loadingMore) return;
    final generation = _readGeneration;
    final scope = ref.read(galleryReadScopeProvider);
    await ref.read(provider.notifier).loadMore();
    if (!mounted ||
        generation != _readGeneration ||
        _applied != filter ||
        !identical(scope, ref.read(galleryReadScopeProvider))) {
      return;
    }
    final after = ref.read(provider).asData?.value;
    if (after == null ||
        after.failure != null ||
        after.loaded <= before.loaded) {
      return;
    }
    final added = after.loaded - before.loaded;
    setState(() {
      _anchor = after.items[after.items.length - added].id;
      _anchorScope = scope;
    });
    // A centered sliver keeps the first appended row at offset zero even when
    // older rows have different heights or leave the bounded metadata window.
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _chooseDates() async {
    final generation = ++_pickerGeneration;
    final permissionRevision = ref.read(galleryPermissionProvider).revision;
    final value = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _range,
    );
    if (!mounted ||
        generation != _pickerGeneration ||
        ref.read(galleryPermissionProvider).revision != permissionRevision ||
        !ref.read(galleryPermissionProvider).canRead ||
        value == null) {
      return;
    }
    _change(() => _range = value);
  }

  GalleryFilter _filter() => switch (_mode) {
    _DateMode.all => GalleryFilter(albumId: _albumId),
    _DateMode.month => GalleryFilter.forLocalMonth(
      albumId: _albumId,
      year: _year,
      month: _month,
    ),
    _DateMode.range => GalleryFilter.forLocalDays(
      albumId: _albumId,
      firstDay: _range!.start,
      lastDay: _range!.end,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    if (widget.preparation.busy) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(GalleryLayout.inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: GalleryLoadingIndicator(label: l10n.sessionPreparing),
            ),
            SizedBox(height: GalleryLayout.gap),
            Text(
              l10n.sessionPreparing,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: GalleryLayout.gap),
            Text(l10n.sessionPreparingBody),
            SizedBox(height: GalleryLayout.gap),
            GalleryAction(
              label: l10n.commonCancel,
              onPressed:
                  widget.preparation.status ==
                      SessionPreparationStatus.cancelling
                  ? null
                  : widget.onBack,
              busy:
                  widget.preparation.status ==
                  SessionPreparationStatus.cancelling,
              kind: GalleryActionKind.secondary,
            ),
          ],
        ),
      );
    }
    final options = ref.watch(galleryAlbumsProvider);
    final gap = SizedBox(height: GalleryLayout.gap);
    Widget padded(Widget child) =>
        Padding(padding: EdgeInsets.all(GalleryLayout.inset), child: child);
    if (options.isLoading) {
      return padded(GalleryLoadingIndicator(label: l10n.filterAlbumsLoading));
    }
    if (options.hasError) {
      return padded(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GalleryNotice(
              message: l10n.filterAlbumsError,
              kind: GalleryNoticeKind.error,
            ),
            gap,
            GalleryAction(
              label: l10n.commonRetry,
              onPressed: () => ref.invalidate(galleryAlbumsProvider),
            ),
          ],
        ),
      );
    }
    final albums = options.requireValue;
    final validAlbum =
        _albumId == null || albums.any((album) => album.id == _albumId);
    final valid = validAlbum && (_mode != _DateMode.range || _range != null);
    final filter = valid ? _applied : null;
    final result = filter == null
        ? null
        : ref.watch(pagedGalleryProvider(filter));
    Object? scope;
    if (filter != null) {
      scope = ref.watch(galleryReadScopeProvider);
      ref.listen(galleryReadScopeProvider, (previous, next) {
        if (identical(previous, next)) return;
        final generation = ++_readGeneration;
        _anchor = null;
        _anchorScope = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && generation == _readGeneration && _scroll.hasClients) {
            _scroll.jumpTo(0);
          }
        });
      });
    }
    final page = result == null || result.isLoading || result.hasError
        ? null
        : result.asData?.value;
    final selectedName = _albumId == null
        ? l10n.filterAllPhotos
        : albums.where((album) => album.id == _albumId).firstOrNull?.name ??
              l10n.filterAlbumUnavailable;
    String dates() => switch (_mode) {
      _DateMode.all => l10n.filterAllDates,
      _DateMode.month => DateFormat.yMMMM(
        l10n.localeName,
      ).format(DateTime(_year, _month)),
      _DateMode.range =>
        _range == null
            ? l10n.filterChooseRange
            : l10n.filterRangeValue(
                MaterialLocalizations.of(
                  context,
                ).formatCompactDate(_range!.start),
                MaterialLocalizations.of(
                  context,
                ).formatCompactDate(_range!.end),
              ),
    };
    final controls = <Widget>[
      if (widget.preparation.failure != null) ...[
        GalleryNotice(
          message: widget.preparation.failure == Failure.emptySelection
              ? l10n.galleryEmpty
              : l10n.sessionPreparationError,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
        gap,
      ],
      if (ref.watch(galleryPermissionProvider).permission ==
          PermissionState.limited) ...[
        GalleryNotice(
          message: l10n.permissionLimited,
          kind: GalleryNoticeKind.warning,
        ),
        gap,
      ],
      DropdownButtonFormField<_AlbumChoice>(
        initialValue: (id: _albumId),
        isExpanded: true,
        isDense: false,
        itemHeight: null,
        decoration: InputDecoration(labelText: l10n.filterAlbum),
        items: [
          DropdownMenuItem(
            value: (id: null),
            child: Text(l10n.filterAllPhotos),
          ),
          for (final album in albums)
            DropdownMenuItem(value: (id: album.id), child: Text(album.name)),
          if (!validAlbum)
            DropdownMenuItem(
              value: (id: _albumId),
              enabled: false,
              child: Text(l10n.filterAlbumUnavailable),
            ),
        ],
        onChanged: (value) {
          if (value != null) _change(() => _albumId = value.id);
        },
      ),
      gap,
      DropdownButtonFormField<_DateMode>(
        initialValue: _mode,
        isExpanded: true,
        isDense: false,
        itemHeight: null,
        decoration: InputDecoration(labelText: l10n.filterDate),
        items: [
          DropdownMenuItem(
            value: _DateMode.all,
            child: Text(l10n.filterAllDates),
          ),
          DropdownMenuItem(
            value: _DateMode.month,
            child: Text(l10n.filterMonth),
          ),
          DropdownMenuItem(
            value: _DateMode.range,
            child: Text(l10n.filterDateRange),
          ),
        ],
        onChanged: (value) {
          if (value != null) _change(() => _mode = value);
        },
      ),
      gap,
      if (_mode == _DateMode.month) ...[
        DropdownButtonFormField<int>(
          key: const ValueKey('month'),
          initialValue: _month,
          isExpanded: true,
          isDense: false,
          itemHeight: null,
          decoration: InputDecoration(labelText: l10n.filterMonth),
          items: [
            for (var month = 1; month <= 12; month++)
              DropdownMenuItem(
                value: month,
                child: Text(
                  DateFormat.MMMM(
                    l10n.localeName,
                  ).format(DateTime(2000, month)),
                ),
              ),
          ],
          onChanged: (value) {
            if (value != null) _change(() => _month = value);
          },
        ),
        gap,
        DropdownButtonFormField<int>(
          key: const ValueKey('year'),
          initialValue: _year,
          isExpanded: true,
          isDense: false,
          itemHeight: null,
          decoration: InputDecoration(labelText: l10n.filterYear),
          items: [
            for (var year = 1900; year <= 2100; year++)
              DropdownMenuItem(value: year, child: Text(year.toString())),
          ],
          onChanged: (value) {
            if (value != null) _change(() => _year = value);
          },
        ),
        gap,
      ],
      if (_mode == _DateMode.range) ...[
        GalleryAction(
          label: _range == null ? l10n.filterChooseRange : dates(),
          onPressed: _chooseDates,
          kind: GalleryActionKind.secondary,
        ),
        gap,
      ],
      Text(l10n.filterDateHelp),
      gap,
      if (!validAlbum) ...[
        GalleryNotice(
          message: l10n.filterAlbumUnavailable,
          kind: GalleryNoticeKind.warning,
        ),
        gap,
      ],
      GalleryAction(
        label: l10n.filterShowPhotos,
        onPressed: valid
            ? () {
                setState(() => _applied = _filter());
                _reload(_applied!);
              }
            : null,
        busy: result?.isLoading ?? false,
        disabledReason: !valid
            ? (!validAlbum
                  ? l10n.filterAlbumUnavailable
                  : l10n.filterRangeRequired)
            : null,
      ),
      gap,
      GalleryAction(
        label: l10n.commonBack,
        onPressed: widget.onBack,
        kind: GalleryActionKind.secondary,
      ),
      if (filter != null) ...[
        gap,
        Text(selectedName, style: Theme.of(context).textTheme.titleMedium),
        Text(dates()),
        gap,
        if (result!.isLoading)
          GalleryLoadingIndicator(label: l10n.galleryLoading),
        if (result.hasError) ...[
          GalleryNotice(
            message: l10n.galleryError,
            kind: GalleryNoticeKind.error,
          ),
          gap,
          GalleryAction(
            label: l10n.commonRetry,
            onPressed: () => _reload(filter),
          ),
        ],
        if (page != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.filterMatchingPhotos(page.items.length),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (page.nextCursor != null) Text(l10n.filterPreviewLimit),
          if (page.skipped > 0)
            Text(l10n.galleryWindow(page.skipped + 1, page.loaded)),
          if (page.items.isNotEmpty) ...[
            gap,
            GalleryAction(
              label: l10n.commonContinue,
              onPressed:
                  widget.preparation.status == SessionPreparationStatus.created
                  ? null
                  : () => widget.onStart(filter),
            ),
          ],
        ],
      ],
    ];
    final photoCount = page?.items.length ?? 0;
    final rowCount = (photoCount + _columns - 1) ~/ _columns;
    Widget entry(BuildContext context, int index) {
      if (index == 0) {
        return padded(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: controls,
          ),
        );
      }
      if (index > rowCount) {
        return padded(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (page!.failure != null) ...[
                GalleryNotice(
                  message: l10n.galleryPageError,
                  kind: GalleryNoticeKind.error,
                  announce: true,
                ),
                gap,
              ],
              if (page.nextCursor != null)
                GalleryAction(
                  label: page.failure == null
                      ? l10n.galleryLoadMore
                      : l10n.commonRetry,
                  busy: page.loadingMore,
                  onPressed: () => _loadMore(filter!),
                ),
              if (page.skipped > 0 || page.failure == Failure.invalidCursor)
                GalleryAction(
                  label: l10n.galleryReload,
                  kind: GalleryActionKind.secondary,
                  onPressed: () => _reload(filter!),
                ),
            ],
          ),
        );
      }
      final first = (index - 1) * _columns;
      final spacing = GalleryLayout.controlGap;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          GalleryLayout.inset,
          0,
          GalleryLayout.inset,
          spacing,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 608),
            child: Row(
              children: [
                for (var column = 0; column < _columns; column++) ...[
                  if (column > 0) SizedBox(width: spacing),
                  Expanded(
                    child: first + column >= photoCount
                        ? const SizedBox.shrink()
                        : _PhotoTile(
                            key: ValueKey(page!.items[first + column].id),
                            media: page.items[first + column],
                            number: page.skipped + first + column + 1,
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final total = 1 + rowCount + (page == null ? 0 : 1);
    final anchorIndex = identical(scope, _anchorScope)
        ? page?.items.indexWhere((item) => item.id == _anchor) ?? -1
        : -1;
    final anchored = anchorIndex >= 0;
    final lowerStart = anchored ? anchorIndex ~/ _columns + 1 : 0;
    return CustomScrollView(
      controller: _scroll,
      center: _center,
      scrollCacheExtent: const ScrollCacheExtent.pixels(0),
      semanticChildCount: total,
      slivers: [
        if (anchored)
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => entry(context, lowerStart - 1 - index),
              childCount: lowerStart,
              addAutomaticKeepAlives: false,
              semanticIndexCallback: (_, index) => lowerStart - 1 - index,
            ),
          ),
        SliverList(
          key: _center,
          delegate: SliverChildBuilderDelegate(
            (context, index) => entry(context, lowerStart + index),
            childCount: total - lowerStart,
            addAutomaticKeepAlives: false,
            semanticIndexOffset: lowerStart,
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends ConsumerWidget {
  const _PhotoTile({required this.media, required this.number, super.key});

  final MediaRef media;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final request = (
          id: media.id,
          size: galleryThumbnailSize(
            constraints.maxWidth,
            MediaQuery.devicePixelRatioOf(context),
          ),
        );
        final provider = sizedGalleryThumbnailProvider(request);
        final preview = ref.watch(provider);
        final bytes = preview.asData?.value;
        Widget retry() => IconButton(
          tooltip: l10n.galleryPreviewRetry,
          onPressed: () {
            ref.read(thumbnailLoaderProvider).evictCached(request);
            ref.invalidate(provider);
          },
          icon: const Icon(Icons.broken_image_outlined),
        );
        return Semantics(
          container: true,
          explicitChildNodes: true,
          image: true,
          label: l10n.filterPhotoLabel(number),
          child: AspectRatio(
            aspectRatio: 1,
            child: Material(
              color: GalleryPalette.of(context)['surfaceAlt'],
              borderRadius: BorderRadius.circular(GalleryLayout.controlGap),
              clipBehavior: Clip.antiAlias,
              child: preview.isLoading
                  ? Center(
                      child: GalleryLoadingIndicator(
                        label: l10n.photoPreviewLoading,
                        compact: true,
                      ),
                    )
                  : bytes == null || preview.hasError
                  ? retry()
                  : Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => retry(),
                    ),
            ),
          ),
        );
      },
    );
  }
}
