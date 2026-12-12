import 'package:flutter/foundation.dart';

import '../features/cleaning/data/unsupported_trash_gateway.dart';
import '../features/cleaning/domain/trash_gateway.dart';
import 'trash_channel.dart';

/// Availability of a MethodChannel alone is not platform acceptance evidence.
/// iOS remains disabled until the PhotoKit implementation is device-verified.
TrashGateway createTrashGateway({
  required TargetPlatform platform,
  required bool isWeb,
}) {
  if (!isWeb && platform == TargetPlatform.android) {
    return const TrashChannel();
  }
  return const UnsupportedTrashGateway();
}
