import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

import 'src/admin_shell.dart';

void main() {
  runApp(ChocolettyAdminApp());
}

class ChocolettyAdminApp extends StatelessWidget {
  ChocolettyAdminApp({super.key, ChocolettyStore? store})
      : store = store ?? ChocolettyStore.seeded();

  final ChocolettyStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chocoletty Treat Admin',
      debugShowCheckedModeBanner: false,
      theme: ChocolettyTheme.light(isAdmin: true),
      home: AdminShell(store: store),
    );
  }
}
