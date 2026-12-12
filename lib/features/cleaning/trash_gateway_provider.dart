import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/trash_gateway_factory.dart';
import 'domain/trash_gateway.dart';

// ENG-21 owns execution orchestration. Review's preview port stays separate.
final trashGatewayProvider = Provider<TrashGateway>(
  (ref) => createTrashGateway(platform: defaultTargetPlatform, isWeb: kIsWeb),
);
