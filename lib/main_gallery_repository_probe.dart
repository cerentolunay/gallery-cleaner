import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/gallery/presentation/gallery_repository_probe_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: MaterialApp(home: GalleryRepositoryProbeScreen()),
    ),
  );
}
