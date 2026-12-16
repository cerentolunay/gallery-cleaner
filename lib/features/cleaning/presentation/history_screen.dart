import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/result.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../domain/session_results_repository.dart';
import '../session_results_providers.dart';
import '../trash_recovery_providers.dart';
import 'widgets/session_history_tile.dart';
import 'widgets/trash_recovery_panel.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({
    required this.onBack,
    required this.onOpenResult,
    super.key,
  });
  final VoidCallback onBack;
  final ValueChanged<String> onOpenResult;
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  SessionHistoryCursor? _after;
  final _previous = <SessionHistoryCursor?>[];
  bool _clearing = false, _clearFailed = false;
  int? _cleared;

  Future<void> _clear() async {
    if (_clearing) return;
    final l10n = GalleryLocalizations.of(context);
    setState(() {
      _clearing = true;
      _clearFailed = false;
      _cleared = null;
    });
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        actionsOverflowButtonSpacing: GalleryLayout.controlGap,
        scrollable: true,
        title: Text(l10n.historyClearTitle),
        content: Text(l10n.historyClearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.historyClear),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _clearing = false);
      return;
    }
    Result<int> result;
    try {
      result = await ref.read(sessionResultsRepositoryProvider).clear();
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!mounted) return;
    setState(() {
      _clearing = false;
      _clearFailed = result is Failed<int>;
      _cleared = result is Success<int> ? result.value : null;
      if (result is Success<int>) {
        _after = null;
        _previous.clear();
      }
    });
    if (result is Success<int>) {
      ref.invalidate(sessionHistoryPageProvider);
      ref.invalidate(sessionResultProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final history = ref.watch(sessionHistoryPageProvider(_after));
    final page = history.asData?.value;
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final disabled = _clearing || recovery.busy || recovery.blocked;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_clearing) widget.onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.historyTitle),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: EdgeInsets.all(GalleryLayout.inset),
                children: [
                  const TrashRecoveryPanel(),
                  Text(
                    l10n.historyIntro,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: GalleryPalette.of(context)['muted'],
                    ),
                  ),
                  SizedBox(height: GalleryLayout.gap),
                  if (history.isLoading)
                    Center(
                      child: GalleryLoadingIndicator(label: l10n.commonLoading),
                    )
                  else if (history.hasError || page == null)
                    GalleryStateView(
                      title: l10n.resultLoadError,
                      icon: Icons.error_outline_rounded,
                      compact: true,
                      actionLabel: l10n.commonRetry,
                      onAction: _clearing
                          ? null
                          : () => ref.invalidate(
                              sessionHistoryPageProvider(_after),
                            ),
                    )
                  else ...[
                    if (page.items.isEmpty)
                      GalleryStateView(
                        title: l10n.historyEmpty,
                        icon: Icons.history_rounded,
                        compact: true,
                      ),
                    for (var index = 0; index < page.items.length; index++) ...[
                      if (index > 0) const Divider(height: 1),
                      SessionHistoryTile(
                        result: page.items[index],
                        onOpen: _clearing
                            ? null
                            : () => widget.onOpenResult(
                                page.items[index].sessionId,
                              ),
                      ),
                    ],
                    if (_previous.isNotEmpty) ...[
                      SizedBox(height: GalleryLayout.gap),
                      GalleryAction(
                        label: l10n.reviewPrevious,
                        kind: GalleryActionKind.secondary,
                        onPressed: _clearing
                            ? null
                            : () => setState(
                                () => _after = _previous.removeLast(),
                              ),
                      ),
                    ],
                    if (page.next != null) ...[
                      SizedBox(height: GalleryLayout.gap),
                      GalleryAction(
                        label: l10n.historyMore,
                        kind: GalleryActionKind.secondary,
                        onPressed: _clearing
                            ? null
                            : () => setState(() {
                                _previous.add(_after);
                                _after = page.next;
                              }),
                      ),
                    ],
                  ],
                  if (_clearFailed) ...[
                    SizedBox(height: GalleryLayout.gap),
                    GalleryNotice(
                      message: l10n.historyClearFailed,
                      kind: GalleryNoticeKind.error,
                      announce: true,
                    ),
                  ],
                  if (_cleared != null) ...[
                    SizedBox(height: GalleryLayout.gap),
                    GalleryNotice(
                      message: l10n.historyCleared(_cleared!),
                      announce: true,
                    ),
                  ],
                  SizedBox(height: GalleryLayout.gap),
                  GalleryAction(
                    label: l10n.historyClear,
                    kind: GalleryActionKind.secondary,
                    busy: _clearing,
                    onPressed: disabled || page == null || page.items.isEmpty
                        ? null
                        : _clear,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
