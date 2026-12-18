import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class InventoryCatalogScreen extends StatefulWidget {
  const InventoryCatalogScreen({super.key, required this.store});

  final ChocolettyStore store;

  @override
  State<InventoryCatalogScreen> createState() => _InventoryCatalogScreenState();
}

class _InventoryCatalogScreenState extends State<InventoryCatalogScreen> {
  int _segment = 1; // Default to Selling Catalog so Admin sees products immediately

  static const Map<String, String> _studioAssets = {
    'Dubai Pistachio Kunafa Bar': 'assets/images/kunafa_bar.jpg',
    'Dark 70% Gold Foil Bar': 'assets/images/dark_bar.jpg',
    'Hazelnut Praline Bar': 'assets/images/hazelnut_bar.jpg',
    'Ruby Berry Bark': 'assets/images/ruby_bark.jpg',
    'Velvet Truffle Box': 'assets/images/truffle_box.jpg',
    'Caramel Tin Hamper': 'assets/images/caramel_tin.jpg',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalog, New Arrivals & Stock'),
        actions: [
          if (_segment == 1)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed: () => _openProductDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Product'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.storefront_outlined),
                    label: Text('Selling Catalog & New Arrivals'),
                  ),
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.inventory_2_outlined),
                    label: Text('Cacao & Foil Stock'),
                  ),
                ],
                selected: {_segment},
                onSelectionChanged: (set) => setState(() => _segment = set.first),
              ),
            ),
          ),
          Expanded(
            child: _segment == 1
                ? _buildCatalogList()
                : _buildIngredientsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildIngredientsList() {
    final ingredients = widget.store.ingredients;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: ingredients.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = ingredients[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: ChocolettyColors.cocoaDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (item.isLowStock)
                            const StatusPill(
                              label: 'LOW STOCK',
                              color: ChocolettyColors.berrySeal,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.category} • Supplier: ${item.supplier} • ${formatInr(item.costPerUnitInr)}/${item.unit}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: ChocolettyColors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Available: ${item.stockQty} ${item.unit} (Reorder <= ${item.reorderLevel} ${item.unit})',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: item.isLowStock
                              ? ChocolettyColors.berrySeal
                              : ChocolettyColors.mintVerified,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () =>
                      widget.store.restockIngredient(item.id, 10),
                  child: const Text('+10 Restock'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCatalogList() {
    final products = widget.store.products;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: products.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final product = products[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (product.imageAssetPath != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          product.imageAssetPath!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              CocoaSwatchBadge(cocoaBase: product.cocoaBase),
                        ),
                      )
                    else
                      CocoaSwatchBadge(
                        cocoaBase: product.cocoaBase,
                        compact: true,
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: ChocolettyColors.cocoaDark,
                                  ),
                                ),
                              ),
                              if (product.isNewArrival)
                                const StatusPill(
                                  label: 'NEW ARRIVAL',
                                  color: ChocolettyColors.berrySeal,
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${formatInr(product.priceInr)} (MRP ${formatInr(product.mrpInr)} • ${product.discountPercent}% off) • ${product.weightGrams}g',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: ChocolettyColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: product.isAvailable,
                      onChanged: (_) =>
                          widget.store.toggleProductAvailability(product.id),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilterChip(
                      label: const Text('New Arrival'),
                      selected: product.isNewArrival,
                      onSelected: (_) =>
                          widget.store.toggleNewArrival(product.id),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _openProductDialog(context, existing: product),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          widget.store.updateProductStock(product.id, -5),
                      child: const Text('-5'),
                    ),
                    FilledButton(
                      onPressed: () =>
                          widget.store.updateProductStock(product.id, 10),
                      child: Text('+10 (${product.stockUnits})'),
                    ),
                    IconButton(
                      tooltip: 'Delete Product',
                      onPressed: () => widget.store.deleteProduct(product.id),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: ChocolettyColors.berrySeal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openProductDialog(BuildContext context, {ChocolateProduct? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.priceInr.round().toString() : '350',
    );
    final mrpCtrl = TextEditingController(
      text: existing != null ? existing.mrpInr.round().toString() : '440',
    );
    final weightCtrl = TextEditingController(
      text: existing != null ? existing.weightGrams.toString() : '100',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? existing.stockUnits.toString() : '25',
    );
    final videoFileCtrl = TextEditingController(
      text: existing?.productVideoFileName ?? '',
    );

    CocoaBase cocoaBase = existing?.cocoaBase ?? CocoaBase.dark70;
    SealType sealType = existing?.defaultSeal ?? SealType.goldFoil;
    ChocolateCategory category =
        existing?.category ?? ChocolateCategory.signatureBars;
    String selectedAsset =
        existing?.imageAssetPath ?? 'assets/images/dark_bar.jpg';
    bool isNewArrival = existing?.isNewArrival ?? true;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? 'Add New Chocolate Product'
                    : 'Edit ${existing.name}',
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Product Name'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter product name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: subtitleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Subtitle (e.g. Roasted almond • Gold foil)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Product Description',
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _studioAssets.containsValue(selectedAsset)
                            ? selectedAsset
                            : _studioAssets.values.first,
                        decoration: const InputDecoration(
                          labelText: 'Studio Product Image',
                        ),
                        items: _studioAssets.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.value,
                                child: Text(e.key),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => selectedAsset = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<ChocolateCategory>(
                        value: category,
                        decoration:
                            const InputDecoration(labelText: 'Category'),
                        items: ChocolateCategory.values
                            .where((c) => c != ChocolateCategory.customCreations)
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => category = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<CocoaBase>(
                        value: cocoaBase,
                        decoration:
                            const InputDecoration(labelText: 'Cacao Base'),
                        items: CocoaBase.values
                            .map(
                              (b) => DropdownMenuItem(
                                value: b,
                                child: Text(b.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => cocoaBase = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<SealType>(
                        value: sealType,
                        decoration:
                            const InputDecoration(labelText: 'Default Seal'),
                        items: SealType.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => sealType = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: priceCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Sell Price (₹)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: mrpCtrl,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'MRP (₹)'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: weightCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Weight (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'Stock'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: videoFileCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Product Video File / URL (optional .mp4)',
                          prefixIcon: Icon(Icons.video_file_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Show in New Arrivals'),
                        value: isNewArrival,
                        onChanged: (v) =>
                            setDialogState(() => isNewArrival = v),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    final sell = double.tryParse(priceCtrl.text) ?? 350;
                    final mrp = double.tryParse(mrpCtrl.text) ?? (sell + 80);
                    final product = ChocolateProduct(
                      id: existing?.id ??
                          'prod-${DateTime.now().microsecondsSinceEpoch}',
                      name: nameCtrl.text.trim(),
                      subtitle: subtitleCtrl.text.trim().isEmpty
                          ? '${cocoaBase.label} • ${sealType.badgeText}'
                          : subtitleCtrl.text.trim(),
                      description: descCtrl.text.trim().isEmpty
                          ? 'Crafted fresh in small batches and sealed with ${sealType.label}.'
                          : descCtrl.text.trim(),
                      category: category,
                      cocoaBase: cocoaBase,
                      priceInr: sell,
                      mrpInr: mrp < sell ? sell : mrp,
                      weightGrams: int.tryParse(weightCtrl.text) ?? 100,
                      defaultSeal: sealType,
                      tastingNotes: [cocoaBase.label, sealType.badgeText],
                      stockUnits: int.tryParse(stockCtrl.text) ?? 20,
                      imageAssetPath: selectedAsset,
                      galleryAssets: [selectedAsset],
                      productVideoFileName: videoFileCtrl.text.trim().isEmpty
                          ? null
                          : videoFileCtrl.text.trim(),
                      isNewArrival: isNewArrival,
                      rating: existing?.rating ?? 4.9,
                      reviewCount: existing?.reviewCount ?? 48,
                    );
                    widget.store.updateProduct(product);
                    Navigator.pop(dialogContext);
                  },
                  child: Text(existing == null ? 'Publish' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
