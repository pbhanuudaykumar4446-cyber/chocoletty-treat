import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key, required this.store});

  final ChocolettyStore store;

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  OrderStage? _stageFilter;

  @override
  Widget build(BuildContext context) {
    final allOrders = widget.store.orders;
    final orders = _stageFilter == null
        ? allOrders
        : allOrders.where((o) => o.stage == _stageFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Orders & Fulfillment'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('All (${allOrders.length})'),
                    selected: _stageFilter == null,
                    onSelected: (_) => setState(() => _stageFilter = null),
                  ),
                ),
                ...OrderStage.values.map(
                  (stage) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(stage.label),
                      selected: _stageFilter == stage,
                      onSelected: (_) => setState(() => _stageFilter = stage),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? const Center(
                    child: Text(
                      'No orders in this stage.',
                      style: TextStyle(color: ChocolettyColors.mutedText),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    order.orderCode,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: ChocolettyColors.cocoaDark,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: order.sealCode,
                                    color: ChocolettyColors.berrySeal,
                                  ),
                                  const Spacer(),
                                  StatusPill(
                                    label: order.stage.label,
                                    color: order.stage == OrderStage.delivered
                                        ? ChocolettyColors.mintVerified
                                        : ChocolettyColors.caramelGold,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${order.customerName} (${order.customerPhone})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ChocolettyColors.cocoaDark,
                                ),
                              ),
                              Text(
                                order.deliveryAddress,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: ChocolettyColors.mutedText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ...order.items.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '• ${item.quantity}x ${item.title} — ${item.sealType.label}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (item.customSpec != null)
                                        Text(
                                          '  Fill: ${item.customSpec!.filling} | Toppings: ${item.customSpec!.toppings.join(', ')} | Seal Text: "${item.customSpec!.customSealText}"',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: ChocolettyColors.milkCocoa,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(height: 20),
                              Row(
                                children: [
                                  Text(
                                    'Total: ${formatInr(order.totalInr)}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: ChocolettyColors.cocoaDark,
                                    ),
                                  ),
                                  const Spacer(),
                                  FilledButton(
                                    onPressed: order.stage.next == null
                                        ? null
                                        : () => widget.store
                                            .advanceOrderStage(order.id),
                                    child: Text(
                                      order.stage.next == null
                                          ? 'Delivered'
                                          : 'Mark ${order.stage.next!.label}',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
