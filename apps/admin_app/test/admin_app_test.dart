import 'package:chocoletty_admin_app/main.dart';
import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders Chocoletty Admin dashboard and making pipeline',
      (tester) async {
    final store = ChocolettyStore.seeded();
    await tester.pumpWidget(ChocolettyAdminApp(store: store));

    expect(find.text('Chocoletty Operations'), findsOneWidget);
    expect(find.text('Sealing & QA Station Queue'), findsOneWidget);
  });
}
