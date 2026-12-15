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
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: GalleryPalette.of(context)['border']),
          ),
        ),
        child: NavigationBar(
          height: MediaQuery.textScalerOf(context).scale(12) > 18 ? 96 : 72,
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            if (index != navigationShell.currentIndex) {
              navigationShell.goBranch(index);
            }
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l10n.homeTitle,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_outlined),
              selectedIcon: const Icon(Icons.history),
              label: l10n.historyTitle,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: l10n.settingsTitle,
            ),
          ],
        ),
      ),
    );
  }
}
