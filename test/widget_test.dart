import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const HomeBookApp());
  });
}
