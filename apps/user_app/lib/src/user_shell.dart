import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

import 'screens/cart_screen.dart';
import 'screens/custom_maker_screen.dart';
import 'screens/help_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/storefront_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key, required this.store});

  final ChocolettyStore store;

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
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

  void _goToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final screens = [
      StorefrontScreen(
        store: store,
        onOpenMaker: () => _goToTab(1),
        onOpenCart: () => _goToTab(2),
      ),
      CustomMakerScreen(
        store: store,
        onAddedToCart: () => _goToTab(2),
      ),
      CartScreen(
        store: store,
        onOrderPlaced: () => _goToTab(3),
        onBrowseStore: () => _goToTab(0),
      ),
      OrdersScreen(store: store),
      HelpScreen(store: store),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;
        final cartCount = store.cartCount;

        return Scaffold(
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _goToTab,
                  extended: constraints.maxWidth >= 1120,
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
                            Icons.bakery_dining_rounded,
                            color: ChocolettyColors.goldHighlight,
                          ),
                        ),
                        if (constraints.maxWidth >= 1120) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Chocoletty Treat',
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
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront_rounded),
                      label: Text('Shop'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.auto_fix_high_outlined),
                      selectedIcon: Icon(Icons.auto_fix_high_rounded),
                      label: Text('Make Bar'),
                    ),
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: cartCount > 0,
                        label: Text('$cartCount'),
                        child: const Icon(Icons.shopping_bag_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: cartCount > 0,
                        label: Text('$cartCount'),
                        child: const Icon(Icons.shopping_bag_rounded),
                      ),
                      label: const Text('Bag'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.local_shipping_outlined),
                      selectedIcon: Icon(Icons.local_shipping_rounded),
                      label: Text('Track'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.support_agent_outlined),
                      selectedIcon: Icon(Icons.support_agent_rounded),
                      label: Text('Help'),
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
                  onDestinationSelected: _goToTab,
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront_rounded),
                      label: 'Shop',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.auto_fix_high_outlined),
                      selectedIcon: Icon(Icons.auto_fix_high_rounded),
                      label: 'Make Bar',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: cartCount > 0,
                        label: Text('$cartCount'),
                        child: const Icon(Icons.shopping_bag_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: cartCount > 0,
                        label: Text('$cartCount'),
                        child: const Icon(Icons.shopping_bag_rounded),
                      ),
                      label: 'Bag',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.local_shipping_outlined),
                      selectedIcon: Icon(Icons.local_shipping_rounded),
                      label: 'Track',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.support_agent_outlined),
                      selectedIcon: Icon(Icons.support_agent_rounded),
                      label: 'Help',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
