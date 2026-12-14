import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/gallery/data/ios_gallery_permission_gateway.dart';
import 'features/gallery/gallery_permission_providers.dart';
import 'features/gallery/presentation/gallery_permission_probe_screen.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        if (kDebugMode &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS)
          galleryPermissionGatewayProvider.overrideWith(
            (ref) => IosGalleryPermissionGateway(),
          ),
      ],
      child: const MaterialApp(home: GalleryPermissionProbeScreen()),
    ),
  );
}
