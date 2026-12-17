import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gallery_localizations.dart';
import '../theme.dart';

/// Branch navigators retain tab scroll and local view state. Feature sessions,
/// permission, confirmation and results remain outside the tab shell.
class GalleryTabShell extends StatelessWidget {
  const GalleryTabShell({required this.navigationShell, super.key});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final colors = GalleryPalette.of(context);
    final destinations = [
      (l10n.homeTitle, Icons.home_outlined, Icons.home),
      (l10n.historyTitle, Icons.history_outlined, Icons.history),
      (l10n.settingsTitle, Icons.settings_outlined, Icons.settings),
    ];
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: DecoratedBox(
              key: const ValueKey('top-navigation'),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: colors['border'])),
              ),
              child: Align(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 608),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Tooltips and semantics retain every destination label
                      // when narrow screens or large text need icon controls.
                      final compact =
                          constraints.maxWidth < 360 ||
                          MediaQuery.textScalerOf(context).scale(16) > 22;
                      return Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: GalleryLayout.inset,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            for (
                              var index = 0;
                              index < destinations.length;
                              index++
                            ) ...[
                              if (index == 1) const Spacer(),
                              if (index > 1)
                                SizedBox(width: GalleryLayout.controlGap),
                              Semantics(
                                selected: navigationShell.currentIndex == index,
                                child: _destination(
                                  context,
                                  index: index,
                                  label: destinations[index].$1,
                                  icon: destinations[index].$2,
                                  selectedIcon: destinations[index].$3,
                                  iconOnly: compact || index == 0,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: navigationShell,
            ),
          ),
        ],
      ),
    );
  }

  Widget _destination(
    BuildContext context, {
    required int index,
    required String label,
    required IconData icon,
    required IconData selectedIcon,
    required bool iconOnly,
  }) {
    final selected = navigationShell.currentIndex == index;
    void select() {
      if (!selected) navigationShell.goBranch(index);
    }

    final key = ValueKey(
      'navigation-${['home', 'history', 'settings'][index]}',
    );
    final background = selected
        ? Theme.of(context).colorScheme.primaryContainer
        : null;
    if (iconOnly) {
      return IconButton(
        key: key,
        tooltip: label,
        isSelected: selected,
        constraints: BoxConstraints.tightFor(
          width: GalleryLayout.minTap,
          height: GalleryLayout.minTap,
        ),
        style: IconButton.styleFrom(backgroundColor: background),
        onPressed: select,
        icon: Icon(icon),
        selectedIcon: Icon(selectedIcon),
      );
    }
    return TextButton.icon(
      key: key,
      onPressed: select,
      style: TextButton.styleFrom(backgroundColor: background),
      icon: Icon(selected ? selectedIcon : icon),
      label: Text(label),
    );
  }
}
