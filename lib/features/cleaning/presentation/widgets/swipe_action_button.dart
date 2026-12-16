import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// A labeled decision control. The caller owns eligibility and persistence.
class SwipeActionButton extends StatelessWidget {
  const SwipeActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.backgroundRole = 'surfaceAlt',
    this.foregroundRole = 'onSurface',
    this.compact = false,
    super.key,
  });

  final String label, backgroundRole, foregroundRole;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = GalleryPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          tooltip: label,
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            minimumSize: Size.square(GalleryLayout.minTap + (compact ? 0 : 12)),
            iconSize: compact ? 24 : 28,
            backgroundColor: colors[backgroundRole],
            foregroundColor: colors[foregroundRole],
            disabledBackgroundColor: colors['disabled'],
            disabledForegroundColor: colors['onDisabled'],
            shape: const CircleBorder(),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: onPressed == null
                  ? colors['onDisabled']
                  : colors['onSurface'],
            ),
          ),
        ),
      ],
    );
  }
}
