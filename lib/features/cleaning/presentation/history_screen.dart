import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/result.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../domain/session_results_repository.dart';
import '../session_results_providers.dart';
import '../trash_recovery_providers.dart';
import 'result_screen.dart';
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
      canPop: !_clearing,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.historyTitle),
          leading: BackButton(onPressed: _clearing ? null : widget.onBack),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: EdgeInsets.all(GalleryLayout.inset),
                children: [
                  const TrashRecoveryPanel(),
                  if (history.isLoading)
                    Center(
                      child: GalleryLoadingIndicator(label: l10n.commonLoading),
                    )
                  else if (history.hasError || page == null) ...[
                    GalleryNotice(
                      message: l10n.resultLoadError,
                      kind: GalleryNoticeKind.error,
                    ),
                    GalleryAction(
                      label: l10n.commonRetry,
                      onPressed: _clearing
                          ? null
                          : () => ref.invalidate(
                              sessionHistoryPageProvider(_after),
                            ),
                    ),
                  ] else ...[
                    if (page.items.isEmpty) Text(l10n.historyEmpty),
                    for (final item in page.items)
                      Padding(
                        padding: EdgeInsets.only(top: GalleryLayout.gap),
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(GalleryLayout.inset),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SessionResultSummary(result: item),
                                SizedBox(height: GalleryLayout.controlGap),
                                GalleryAction(
                                  label: l10n.homeViewSession,
                                  kind: GalleryActionKind.secondary,
                                  onPressed: _clearing
                                      ? null
                                      : () =>
                                            widget.onOpenResult(item.sessionId),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
                  SizedBox(height: GalleryLayout.gap),
                  GalleryAction(
                    label: l10n.commonBack,
                    onPressed: _clearing ? null : widget.onBack,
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
