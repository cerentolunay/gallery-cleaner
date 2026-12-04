import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../gallery_preview_providers.dart';

class GalleryPreviewScreen extends ConsumerWidget {
  const GalleryPreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = switch (ref.watch(galleryPreviewProvider)) {
      Success(:final value) => 'Sample photos: $value',
      Failed(failure: Failure.galleryUnavailable) =>
        'Sample gallery unavailable',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Gallery Cleaner')),
      body: SafeArea(child: Center(child: Text(status))),
    );
  }
}
