import 'package:flutter_test/flutter_test.dart';
import 'package:valkiric_mobile/main.dart';

void main() {
  testWidgets('ValkiricApp loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ValkiricApp());
    expect(find.text('VALKIRIC'), findsWidgets);
  });
}
