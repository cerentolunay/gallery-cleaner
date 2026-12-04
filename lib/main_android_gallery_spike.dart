import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/gallery/presentation/android_gallery_probe_screen.dart';

/// Opt-in ENG-05 entry point. The normal application remains unchanged.
void main() {
  runApp(
    const ProviderScope(child: MaterialApp(home: AndroidGalleryProbeScreen())),
  );
}
