import 'package:flutter_test/flutter_test.dart';

import 'package:fitness_app/main.dart'; // Ensure this path is correct

void main() {
  testWidgets('Steps counter increments test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const FitnessApp()); // Updated class name

    // Verify that steps and calories start at 0.
    expect(find.text('0'), findsNWidgets(2)); // Steps and Calories both display 0 initially

    // Tap the "Add 100 Steps" button and trigger a frame.
    await tester.tap(find.text('Add 100 Steps'));
    await tester.pump();

    // Verify that steps increased to 100 and calories increased to 4.2.
    expect(find.text('100'), findsOneWidget);
    expect(find.text('4.20 kcal'), findsOneWidget);
  });
}
