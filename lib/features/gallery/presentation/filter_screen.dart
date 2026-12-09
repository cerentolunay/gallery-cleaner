import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../application/gallery_albums_provider.dart';
import '../application/gallery_controller.dart';
import '../domain/gallery_filter.dart';
import '../domain/media_ref.dart';
import '../domain/permission_state.dart';
import '../gallery_permission_providers.dart';

enum _DateMode { all, month, range }

typedef _AlbumChoice = ({String? id});

/// FIL: read-only filter preview. Session creation is owned by ENG-14.
class FilterScreen extends ConsumerWidget {
  const FilterScreen({required this.onBack, super.key});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(galleryPermissionProvider);
    final l10n = GalleryLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.filterTitle),
        leading: BackButton(onPressed: onBack),
      ),
      body: SafeArea(
        child: !access.canRead
            ? Padding(
                padding: EdgeInsets.all(GalleryLayout.inset),
                child: GalleryNotice(message: l10n.permissionRevoked),
              )
            : _FilterBody(key: ValueKey(access.revision), onBack: onBack),
      ),
    );
  }
}

class _FilterBody extends ConsumerStatefulWidget {
  const _FilterBody({required this.onBack, super.key});
  final VoidCallback onBack;
  @override
  ConsumerState<_FilterBody> createState() => _FilterBodyState();
}

class _FilterBodyState extends ConsumerState<_FilterBody> {
  String? _albumId;
  _DateMode _mode = _DateMode.all;
  int _month = DateTime.now().month;
  int _year = DateTime.now().year;
  DateTimeRange? _range;
  GalleryFilter? _applied;
  int _pickerGeneration = 0;

  void _change(VoidCallback edit) => setState(() {
    _pickerGeneration++;
    edit();
    // Stop watching the old family immediately, including its thumbnails.
    _applied = null;
  });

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
        : ref.watch(galleryControllerProvider(filter));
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
                ref.invalidate(galleryControllerProvider(_applied!));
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
            onPressed: () => ref.invalidate(galleryControllerProvider(filter)),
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
          if (page.items.isNotEmpty) ...[gap, Text(l10n.filterSessionPending)],
        ],
      ],
    ];
    return ListView.builder(
      itemCount: 1 + (page?.items.length ?? 0),
      itemBuilder: (context, index) => index == 0
          ? padded(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: controls,
              ),
            )
          : padded(_PhotoRow(media: page!.items[index - 1], number: index)),
    );
  }
}

class _PhotoRow extends ConsumerWidget {
  const _PhotoRow({required this.media, required this.number});
  final MediaRef media;
  final int number;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final preview = ref.watch(galleryThumbnailProvider(media.id));
    final date = media.capturedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.filterPhotoLabel(number),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          date == null
              ? l10n.filterUnknownDate
              : MaterialLocalizations.of(
                  context,
                ).formatCompactDate(date.toLocal()),
        ),
        SizedBox(height: GalleryLayout.controlGap),
        GalleryPhotoPreview(
          bytes: preview.isLoading || preview.hasError
              ? null
              : preview.asData?.value,
          loading: preview.isLoading,
          semanticLabel: l10n.filterPhotoLabel(number),
        ),
      ],
    );
  }
}
