import 'package:flutter_test/flutter_test.dart';
import 'package:engineering_hub/main.dart';

void main() {
  testWidgets('App starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const GraminAIHub());

    expect(find.byType(GraminAIHub), findsOneWidget);
  });
}