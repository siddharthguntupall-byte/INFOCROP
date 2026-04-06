import 'package:flutter_test/flutter_test.dart';
// Replace 'info_crop' with the `name:` from your pubspec.yaml if it's different.
import 'package:infocrop/main.dart';

void main() {
  testWidgets('app builds and shows title', (WidgetTester tester) async {
    // InfoCropApp has a const constructor
    await tester.pumpWidget(const InfoCropApp());
    await tester.pumpAndSettle();

    // Basic sanity check — changes depending on what your initial screen shows.
    expect(find.text('INFOCROP'), findsOneWidget);
  });
}
