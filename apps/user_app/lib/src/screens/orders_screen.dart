import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key, required this.store});

  final ChocolettyStore store;

  @override
  Widget build(BuildContext context) {
    final orders = store.orders;
    final batchesById = {
      for (final b in store.batches) b.id: b,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Making & Seal Tracker'),
      ),
      body: orders.isEmpty
          ? const Center(
              child: Text(
                'No orders yet. Craft or select chocolates to track them live.',
                style: TextStyle(color: ChocolettyColors.mutedText),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final order = orders[index];
                final batch =
                    order.batchId != null ? batchesById[order.batchId] : null;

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
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: ChocolettyColors.cocoaDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(
                              label: order.sealCode,
                              color: ChocolettyColors.berrySeal,
                              icon: Icons.verified_user_rounded,
                            ),
                            const Spacer(),
                            Text(
                              formatInr(order.totalInr),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: ChocolettyColors.cocoaDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${order.customerName} • Placed ${formatShortDateTime(order.createdAt)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: ChocolettyColors.mutedText,
                          ),
                        ),
                        if (batch != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ChocolettyColors.warmSand,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.thermostat_rounded,
                                  size: 18,
                                  color: ChocolettyColors.cocoaRich,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Batch ${batch.batchCode} • ${batch.temperTempC.toStringAsFixed(1)}°C • Chocolatier: ${batch.assignedChocolatier}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: ChocolettyColors.cocoaDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.quantity}x ${item.title} (${item.sealType.badgeText})',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: ChocolettyColors.cocoaDark,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatInr(item.lineTotalInr),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: ChocolettyColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 22),
                        OrderTrackingTimeline(currentStage: order.stage),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
