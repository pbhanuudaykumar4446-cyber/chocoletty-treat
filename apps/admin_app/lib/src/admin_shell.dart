import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_orders_screen.dart';
import 'screens/inventory_catalog_screen.dart';
import 'screens/production_sealing_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.store});

  final ChocolettyStore store;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChange);
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final screens = [
      AdminDashboardScreen(
        store: store,
        onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      ProductionSealingScreen(store: store),
      AdminOrdersScreen(store: store),
      InventoryCatalogScreen(store: store),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 860;
        final pendingOrders = store.pendingOrdersCount;
        final activeBatches = store.activeBatchesCount;

        return Scaffold(
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  extended: constraints.maxWidth >= 1140,
                  backgroundColor: ChocolettyColors.ivorySurface,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ChocolettyColors.cocoaDark,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.precision_manufacturing_rounded,
                            color: ChocolettyColors.goldHighlight,
                          ),
                        ),
                        if (constraints.maxWidth >= 1140) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Chocoletty Admin',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: ChocolettyColors.cocoaDark,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  destinations: [
                    const NavigationRailDestination(
                      icon: Icon(Icons.space_dashboard_outlined),
                      selectedIcon: Icon(Icons.space_dashboard_rounded),
                      label: Text('Overview'),
                    ),
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: activeBatches > 0,
                        label: Text('$activeBatches'),
                        child: const Icon(Icons.factory_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: activeBatches > 0,
                        label: Text('$activeBatches'),
                        child: const Icon(Icons.factory_rounded),
                      ),
                      label: const Text('Making & Seal'),
                    ),
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: pendingOrders > 0,
                        label: Text('$pendingOrders'),
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: pendingOrders > 0,
                        label: Text('$pendingOrders'),
                        child: const Icon(Icons.receipt_long_rounded),
                      ),
                      label: const Text('Orders'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2_rounded),
                      label: Text('Stock & Menu'),
                    ),
                  ],
                ),
              if (isWide) const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: screens,
                ),
              ),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.space_dashboard_outlined),
                      selectedIcon: Icon(Icons.space_dashboard_rounded),
                      label: 'Overview',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: activeBatches > 0,
                        label: Text('$activeBatches'),
                        child: const Icon(Icons.factory_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: activeBatches > 0,
                        label: Text('$activeBatches'),
                        child: const Icon(Icons.factory_rounded),
                      ),
                      label: 'Making',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: pendingOrders > 0,
                        label: Text('$pendingOrders'),
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: pendingOrders > 0,
                        label: Text('$pendingOrders'),
                        child: const Icon(Icons.receipt_long_rounded),
                      ),
                      label: 'Orders',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2_rounded),
                      label: 'Stock',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
