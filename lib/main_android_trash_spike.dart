import 'package:flutter/material.dart';

import 'shared/widgets/gallery_diagnostic_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/cleaning/presentation/trash_probe_screen.dart';

void main() => runApp(
  const ProviderScope(child: GalleryDiagnosticApp(home: TrashProbeScreen())),
);
