import 'package:flutter_test/flutter_test.dart';
import 'package:pantau_hidro/main.dart';

void main() {
  testWidgets('PantauHidro app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PantauHidroApp());
    expect(find.text('HIDROPONIK KALE CERDAS'), findsOneWidget);
  });
}
