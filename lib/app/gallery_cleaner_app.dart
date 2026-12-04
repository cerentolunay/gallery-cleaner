import 'package:flutter/material.dart';

import '../features/gallery/presentation/gallery_preview_screen.dart';

class GalleryCleanerApp extends StatelessWidget {
  const GalleryCleanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Gallery Cleaner',
      home: GalleryPreviewScreen(),
    );
  }
}
