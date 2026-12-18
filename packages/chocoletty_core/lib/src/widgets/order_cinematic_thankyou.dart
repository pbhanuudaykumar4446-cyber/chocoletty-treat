import 'package:flutter/material.dart';

import '../models/chocolate_models.dart';
import '../theme/chocoletty_theme.dart';

/// Cinematic Brand Logo celebration shown right after order confirmation.
class OrderCinematicThankYouDialog extends StatefulWidget {
  const OrderCinematicThankYouDialog({
    super.key,
    required this.order,
    required this.onTrackOrder,
  });

  final ChocolateOrder order;
  final VoidCallback onTrackOrder;

  static Future<void> show(
    BuildContext context, {
    required ChocolateOrder order,
    required VoidCallback onTrackOrder,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (context, _, __) => OrderCinematicThankYouDialog(
        order: order,
        onTrackOrder: onTrackOrder,
      ),
    );
  }

  @override
  State<OrderCinematicThankYouDialog> createState() =>
      _OrderCinematicThankYouDialogState();
}

class _OrderCinematicThankYouDialogState
    extends State<OrderCinematicThankYouDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: FadeTransition(
          opacity: _fade,
          child: Container(
            width: 360,
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  ChocolettyColors.cocoaDark,
                  ChocolettyColors.cocoaRich,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: ChocolettyColors.caramelGold,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: ChocolettyColors.caramelGold.withValues(alpha: 0.35),
                  blurRadius: 34,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _scale,
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [
                          ChocolettyColors.goldHighlight,
                          ChocolettyColors.caramelGold,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: ChocolettyColors.goldHighlight
                              .withValues(alpha: 0.55),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.bakery_dining_rounded,
                      size: 46,
                      color: ChocolettyColors.cocoaDark,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'THANK YOU!',
                  style: TextStyle(
                    color: ChocolettyColors.goldHighlight,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your Chocoletty Treat order is confirmed & sealed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ChocolettyColors.caramelGold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${widget.order.orderCode} • ${widget.order.sealCode}',
                        style: const TextStyle(
                          color: ChocolettyColors.goldHighlight,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Paid via ${widget.order.paymentMethod} (${widget.order.paymentId ?? "Verified"})',
                        style: const TextStyle(
                          color: Color(0xFFE7D6C5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ChocolettyColors.caramelGold,
                      foregroundColor: ChocolettyColors.cocoaDark,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onTrackOrder();
                    },
                    icon: const Icon(Icons.local_shipping_rounded),
                    label: const Text('Track Live Making & Seal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
