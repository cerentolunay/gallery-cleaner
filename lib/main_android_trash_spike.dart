import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/cleaning/presentation/trash_probe_screen.dart';

void main() =>
    runApp(const ProviderScope(child: MaterialApp(home: TrashProbeScreen())));
