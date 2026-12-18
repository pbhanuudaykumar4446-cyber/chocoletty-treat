import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class CustomMakerScreen extends StatefulWidget {
  const CustomMakerScreen({
    super.key,
    required this.store,
    required this.onAddedToCart,
  });

  final ChocolettyStore store;
  final VoidCallback onAddedToCart;

  @override
  State<CustomMakerScreen> createState() => _CustomMakerScreenState();
}

class _CustomMakerScreenState extends State<CustomMakerScreen> {
  CocoaBase _cocoaBase = CocoaBase.dark70;
  String _filling = CustomChocolateSpec.fillingPricesInr.keys.first;
  final List<String> _selectedToppings = ['Roasted Hazelnuts', 'Sea Salt Flakes'];
  int _weightGrams = 150;
  SealType _sealType = SealType.goldFoil;
  bool _show360Preview = true;
  final TextEditingController _titleController =
      TextEditingController(text: 'My Signature Treat');
  final TextEditingController _sealTextController =
      TextEditingController(text: 'CRAFTED FOR YOU');
  final TextEditingController _giftNoteController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _sealTextController.dispose();
    _giftNoteController.dispose();
    super.dispose();
  }

  CustomChocolateSpec _buildSpec() {
    final cleanTitle = _titleController.text.trim();
    return CustomChocolateSpec(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      title: cleanTitle.isEmpty ? 'Custom Chocolate Bar' : cleanTitle,
      cocoaBase: _cocoaBase,
      toppings: List<String>.from(_selectedToppings),
      filling: _filling,
      weightGrams: _weightGrams,
      sealType: _sealType,
      customSealText: _sealTextController.text.trim().isEmpty
          ? 'CHOCOLETTY SEAL'
          : _sealTextController.text.trim().toUpperCase(),
      giftNote: _giftNoteController.text.trim(),
    );
  }

  void _toggleTopping(String topping) {
    setState(() {
      if (_selectedToppings.contains(topping)) {
        _selectedToppings.remove(topping);
      } else if (_selectedToppings.length < 3) {
        _selectedToppings.add(topping);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Select up to 3 artisanal toppings per bar.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final spec = _buildSpec();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Chocolate Maker'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Row(
            children: [
              const Text(
                'Live Preview',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: ChocolettyColors.cocoaDark,
                ),
              ),
              const Spacer(),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.threesixty_rounded, size: 16),
                    label: Text('360° 3D'),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.style_outlined, size: 16),
                    label: Text('Label Card'),
                  ),
                ],
                selected: {_show360Preview},
                onSelectionChanged: (s) =>
                    setState(() => _show360Preview = s.first),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_show360Preview)
            Chocolate360Viewer(
              title: spec.title,
              cocoaBase: spec.cocoaBase,
              sealType: spec.sealType,
              customSealText: spec.customSealText,
            )
          else
            _LiveChocolatePreview(spec: spec),
          const SizedBox(height: 18),
          _SectionCard(
            title: '1. Choose Cacao Base',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CocoaBase.values.map((base) {
                final selected = base == _cocoaBase;
                return ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: base.color),
                  label: Text(base.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _cocoaBase = base),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: '2. Center Filling',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CustomChocolateSpec.fillingPricesInr.entries.map((e) {
                final priceLabel =
                    e.value == 0 ? 'Included' : '+${formatInr(e.value)}';
                return ChoiceChip(
                  label: Text('${e.key} ($priceLabel)'),
                  selected: _filling == e.key,
                  onSelected: (_) => setState(() => _filling = e.key),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: '3. Artisanal Toppings (up to 3)',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CustomChocolateSpec.toppingPricesInr.entries.map((e) {
                final selected = _selectedToppings.contains(e.key);
                return FilterChip(
                  label: Text('${e.key} (+${formatInr(e.value)})'),
                  selected: selected,
                  onSelected: (_) => _toggleTopping(e.key),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: '4. Bar Weight & Mold Size',
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 100, label: Text('100g Classic')),
                ButtonSegment(value: 150, label: Text('150g Sharing')),
                ButtonSegment(value: 250, label: Text('250g Reserve')),
              ],
              selected: {_weightGrams},
              onSelectionChanged: (set) {
                setState(() => _weightGrams = set.first);
              },
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: '5. Packaging & Tamper-Evident Seal',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...SealType.values.map((seal) {
                  final selected = seal == _sealType;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _sealType = seal),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: selected
                              ? ChocolettyColors.warmSand
                              : ChocolettyColors.creamCanvas,
                          border: Border.all(
                            color: selected
                                ? ChocolettyColors.cocoaDark
                                : const Color(0xFFE5D7C8),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: ChocolettyColors.cocoaDark,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seal.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: ChocolettyColors.cocoaDark,
                                    ),
                                  ),
                                  Text(
                                    '${seal.description} • ${seal.freshnessDays}d freshness',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: ChocolettyColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '+${formatInr(seal.extraPriceInr)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: ChocolettyColors.cocoaDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                TextField(
                  controller: _titleController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Bar Name (printed on label)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _sealTextController,
                  onChanged: (_) => setState(() {}),
                  maxLength: 24,
                  decoration: const InputDecoration(
                    labelText: 'Embossed Foil / Wax Seal Text',
                    hintText: 'e.g. HAPPY BIRTHDAY RIA',
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _giftNoteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Optional Gift Card Note',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              widget.store.addCustomCreationToCart(spec);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${spec.title} added to bag!'),
                ),
              );
              widget.onAddedToCart();
            },
            icon: const Icon(Icons.verified_rounded),
            label: Text(
              'Craft & Seal This Bar • ${formatInr(spec.unitPriceInr)}',
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveChocolatePreview extends StatelessWidget {
  const _LiveChocolatePreview({required this.spec});

  final CustomChocolateSpec spec;

  @override
  Widget build(BuildContext context) {
    final isLightBase = spec.cocoaBase == CocoaBase.whiteVanilla;
    final textColor = isLightBase ? ChocolettyColors.cocoaDark : Colors.white;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: spec.cocoaBase.color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: ChocolettyColors.caramelGold.withValues(alpha: 0.65),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: ChocolettyColors.caramelGold,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      size: 14,
                      color: ChocolettyColors.cocoaDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      spec.customSealText,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '${spec.weightGrams}g',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            spec.title,
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${spec.cocoaBase.label} • ${spec.filling}',
            style: TextStyle(
              color: textColor.withValues(alpha: 0.85),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Chip(
                label: Text(spec.sealType.badgeText),
                backgroundColor: ChocolettyColors.goldHighlight,
                labelStyle: const TextStyle(
                  color: ChocolettyColors.cocoaDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              ...spec.toppings.map(
                (t) => Chip(
                  label: Text(t),
                  backgroundColor: Colors.white.withValues(alpha: 0.88),
                  labelStyle: const TextStyle(
                    color: ChocolettyColors.cocoaDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Freshness lock: ${spec.sealType.freshnessDays} days',
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.82),
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                formatInr(spec.unitPriceInr),
                style: TextStyle(
                  color: textColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: ChocolettyColors.cocoaDark,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
