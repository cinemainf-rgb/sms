import 'package:flutter_test/flutter_test.dart';
import 'package:sms/main.dart';

void main() {
  testWidgets('FazlakaProApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FazlakaProApp());
    expect(find.textContaining('FAZLAKA PRO'), findsOneWidget);
  });
}
