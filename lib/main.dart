import 'package:flutter/material.dart';

void main() {
  runApp(const GalleryCleanerApp());
}

class GalleryCleanerApp extends StatelessWidget {
  const GalleryCleanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Gallery Cleaner',
      home: Scaffold(
        body: SafeArea(child: Center(child: Text('Gallery Cleaner'))),
      ),
    );
  }
}
