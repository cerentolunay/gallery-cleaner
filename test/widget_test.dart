import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/main.dart';

void main() {
  testWidgets('shows the Gallery Cleaner start screen', (tester) async {
    await tester.pumpWidget(const GalleryCleanerApp());

    expect(find.text('Gallery Cleaner'), findsOneWidget);
  });
}
