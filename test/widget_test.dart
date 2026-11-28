import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mandal_mate/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MandalMateApp()));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(MandalMateApp), findsOneWidget);
  });
}
