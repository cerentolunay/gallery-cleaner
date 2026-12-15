import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/gallery_localizations.dart';
import '../../shared/widgets/gallery_brand.dart';
import '../../shared/widgets/gallery_components.dart';
import '../theme.dart';

class GalleryOnboardingScreen extends StatefulWidget {
  const GalleryOnboardingScreen({
    required this.onComplete,
    this.busy = false,
    super.key,
  });
  final VoidCallback? onComplete;
  final bool busy;
  @override
  State<GalleryOnboardingScreen> createState() =>
      _GalleryOnboardingScreenState();
}

class _GalleryOnboardingScreenState extends State<GalleryOnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (widget.busy) return;
    if (_page == 2) {
      widget.onComplete?.call();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(_page + 1);
    } else {
      _controller.animateToPage(
        _page + 1,
        duration: GalleryMotion.duration(context, 'overlayMs'),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final palette = GalleryPalette.of(context);
    final titles = [
      l10n.welcomeTitle,
      l10n.welcomeSwipeTitle,
      l10n.welcomeSafeTitle,
    ];
    final bodies = [
      l10n.welcomeOrganize,
      l10n.welcomeControls,
      l10n.welcomePrivacy,
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextButton(
                  onPressed: widget.busy ? null : widget.onComplete,
                  child: Text(l10n.welcomeSkip),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: 3,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) => LayoutBuilder(
                  builder: (context, bounds) => SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: GalleryLayout.inset,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),
                            Semantics(
                              header: true,
                              child: Text(
                                titles[index],
                                style: Theme.of(context).textTheme.headlineLarge
                                    ?.copyWith(letterSpacing: -.8),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              bodies[index],
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: palette['muted']),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: math.max(
                                150,
                                math.min(280, bounds.maxHeight * .53),
                              ),
                              child: const GalleryPhotoComposition(),
                            ),
                            if (index == 1) ...[
                              const SizedBox(height: 20),
                              GalleryNotice(message: l10n.candidateHelp),
                            ],
                            if (index == 2) ...[
                              const SizedBox(height: 20),
                              GalleryNotice(message: l10n.trashPolicy),
                              const SizedBox(height: 12),
                              Text(
                                l10n.trashRetention,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: palette['muted']),
                              ),
                            ],
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                GalleryLayout.inset,
                16,
                GalleryLayout.inset,
                20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      Semantics(
                        label: l10n.welcomePage(_page + 1, 3),
                        excludeSemantics: true,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            3,
                            (index) => Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: index == _page ? 22 : 8,
                              height: 4,
                              decoration: BoxDecoration(
                                color:
                                    palette[index == _page
                                        ? 'primary'
                                        : 'primaryLight'],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      GalleryAction(
                        label: _page == 2
                            ? l10n.welcomeStart
                            : l10n.commonContinue,
                        onPressed: widget.busy ? null : _next,
                        busy: widget.busy,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
