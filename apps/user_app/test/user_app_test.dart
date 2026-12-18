import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:chocoletty_user_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders Chocoletty Treat storefront and custom maker tab',
      (tester) async {
    final store = ChocolettyStore.seeded();
    await tester.pumpWidget(ChocolettyUserApp(store: store));

    expect(find.text('Chocoletty Treat'), findsWidgets);
    expect(find.text('Coorg 70% Single-Origin Bar'), findsOneWidget);

    await tester.tap(find.text('Make Bar'));
    await tester.pumpAndSettle();

    expect(find.text('Custom Chocolate Maker'), findsOneWidget);
  });
}
