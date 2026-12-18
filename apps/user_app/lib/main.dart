import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

import 'src/user_shell.dart';

void main() {
  runApp(ChocolettyUserApp());
}

class ChocolettyUserApp extends StatelessWidget {
  ChocolettyUserApp({super.key, ChocolettyStore? store})
      : store = store ?? ChocolettyStore.seeded();

  final ChocolettyStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chocoletty Treat',
      debugShowCheckedModeBanner: false,
      theme: ChocolettyTheme.light(),
      home: UserShell(store: store),
    );
  }
}
