import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({
    super.key,
    required this.store,
    required this.onOrderPlaced,
    required this.onBrowseStore,
  });

  final ChocolettyStore store;
  final VoidCallback onOrderPlaced;
  final VoidCallback onBrowseStore;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  String _paymentMethod = 'Razorpay UPI (GPay / PhonePe)';

  static const _paymentMethods = [
    'Razorpay UPI (GPay / PhonePe)',
    'Razorpay Credit / Debit Card',
    'Razorpay NetBanking / Wallet',
    'Cash on Delivery',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final items = store.cart;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Bag & Razorpay Checkout'),
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 54,
                      color: ChocolettyColors.milkCocoa,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your chocolate bag is empty',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Browse signature bars or craft a custom foil-sealed bar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ChocolettyColors.mutedText),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: widget.onBrowseStore,
                      child: const Text('Explore Chocolates'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ChocolettyColors.warmSand,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.ac_unit_rounded,
                        color: ChocolettyColors.cocoaRich,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          store.deliveryFeeInr == 0
                              ? 'Free insulated cold-pack delivery unlocked!'
                              : 'Add ${formatInr(999 - store.cartSubtotalInr)} more for free cold-pack delivery.',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ChocolettyColors.cocoaDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: ChocolettyColors.cocoaDark,
                                    ),
                                  ),
                                ),
                                StatusPill(
                                  label: item.isCustom ? 'CUSTOM' : 'SIGNATURE',
                                  color: item.isCustom
                                      ? ChocolettyColors.berrySeal
                                      : ChocolettyColors.milkCocoa,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.subtitle,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ChocolettyColors.mutedText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                DropdownButton<SealType>(
                                  value: item.sealType,
                                  underline: const SizedBox.shrink(),
                                  borderRadius: BorderRadius.circular(12),
                                  items: SealType.values
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(
                                            s.label,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (seal) {
                                    if (seal != null) {
                                      store.updateCartItemSeal(item.id, seal);
                                    }
                                  },
                                ),
                                const Spacer(),
                                IconButton(
                                  onPressed: () =>
                                      store.updateCartQuantity(item.id, -1),
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text(
                                  '${item.quantity}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      store.updateCartQuantity(item.id, 1),
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatInr(item.lineTotalInr),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: ChocolettyColors.cocoaDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Chocolates & Sealing',
                          value: formatInr(store.cartSubtotalInr),
                        ),
                        const SizedBox(height: 6),
                        _SummaryRow(
                          label: 'Insulated Gel Delivery',
                          value: store.deliveryFeeInr == 0
                              ? 'FREE'
                              : formatInr(store.deliveryFeeInr),
                        ),
                        const Divider(height: 20),
                        _SummaryRow(
                          label: 'Total Payable',
                          value: formatInr(store.cartTotalInr),
                          bold: true,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _openRazorpaySheet(context),
                            icon: const Icon(Icons.shield_rounded),
                            label: Text(
                              'Pay with Razorpay • ${formatInr(store.cartTotalInr)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  void _openRazorpaySheet(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ChocolettyColors.creamCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF072654),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Razorpay Secure',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatInr(widget.store.cartTotalInr),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: ChocolettyColors.cocoaDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration:
                          const InputDecoration(labelText: 'Phone Number'),
                      validator: (v) => (v == null || v.trim().length < 7)
                          ? 'Enter a valid phone number'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Delivery Address'),
                      validator: (v) => (v == null || v.trim().length < 6)
                          ? 'Enter delivery address'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _paymentMethod,
                      decoration:
                          const InputDecoration(labelText: 'Payment Method'),
                      items: _paymentMethods
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => _paymentMethod = v);
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final rootCtx = this.context;
                          Navigator.pop(sheetContext);

                          // Ultra-fast <1s themed Fruit/Nut loader (no brand logo)
                          await FruitNutLoader.runQuick(rootCtx);

                          final order = widget.store.placeOrder(
                            customerName: _nameController.text,
                            customerPhone: _phoneController.text,
                            deliveryAddress: _addressController.text,
                            paymentMethod: _paymentMethod,
                            paymentId:
                                'pay_Rzp${DateTime.now().millisecondsSinceEpoch % 1000000}',
                          );

                          if (!rootCtx.mounted) return;
                          // Cinematic Brand Logo + THANK YOU celebration
                          await OrderCinematicThankYouDialog.show(
                            rootCtx,
                            order: order,
                            onTrackOrder: widget.onOrderPlaced,
                          );
                        },
                        icon: const Icon(Icons.lock_rounded),
                        label: Text(
                          'Pay ${formatInr(widget.store.cartTotalInr)} & Confirm',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 16 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? ChocolettyColors.cocoaDark : ChocolettyColors.mutedText,
    );
    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text(value, style: style),
      ],
    );
  }
}
