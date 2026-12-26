import 'package:flutter_test/flutter_test.dart';
import 'package:ai_technical_education_hub/main.dart';

void main() {
  testWidgets('App starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const AITechnicalEducationHub());

    expect(find.byType(AITechnicalEducationHub), findsOneWidget);
  });
}
