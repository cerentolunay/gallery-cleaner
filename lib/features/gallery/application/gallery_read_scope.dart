import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';

/// One read epoch for permission, foreground and library changes. No retries
/// are scheduled when the native notification stream fails.
final galleryReadScopeProvider = Provider.autoDispose<Object>((ref) {
  final access = ref.watch(galleryPermissionProvider);
  if (access.canRead) {
    final subscription = ref
        .watch(galleryRepositoryProvider)
        .observeChanges()
        .listen((_) => ref.invalidateSelf(), onError: (Object _) {});
    ref.onDispose(subscription.cancel);
  }
  return Object();
});
