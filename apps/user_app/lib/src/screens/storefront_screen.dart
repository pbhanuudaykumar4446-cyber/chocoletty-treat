import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class StorefrontScreen extends StatelessWidget {
  const StorefrontScreen({
    super.key,
    required this.store,
    required this.onOpenMaker,
    required this.onOpenCart,
  });

  final ChocolettyStore store;
  final VoidCallback onOpenMaker;
  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context) {
    final products = store.filteredProducts;
    final newArrivals = store.newArrivals;
    final heroVideo = store.heroVideo;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: ChocolettyColors.cocoaDark,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.bakery_dining_rounded,
                size: 20,
                color: ChocolettyColors.goldHighlight,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chocoletty Treat',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Luxury Chocolates • Tamper-Sealed',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: ChocolettyColors.mutedText,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (store.cartCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonalIcon(
                onPressed: onOpenCart,
                icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                label: Text('${store.cartCount} • ${formatInr(store.cartTotalInr)}'),
              ),
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Flipkart-style search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: TextField(
                onChanged: store.setSearchQuery,
                decoration: const InputDecoration(
                  hintText: 'Search 70% dark, truffles, hampers, gold foil...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
          ),

          // Background Hero Video Banner (controlled by Admin)
          if (heroVideo.isActive)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _BackgroundVideoHero(
                  heroVideo: heroVideo,
                  onToggleSound: store.toggleHeroVideoSound,
                  onOpenMaker: onOpenMaker,
                ),
              ),
            ),

          // Category Strip
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All Treats'),
                      selected: store.selectedCategory == null &&
                          !store.onlyNewArrivals,
                      onSelected: (_) => store.setCategoryFilter(null),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: const Icon(Icons.fiber_new_rounded, size: 18),
                      label: Text('New Arrivals (${newArrivals.length})'),
                      selected: store.onlyNewArrivals,
                      onSelected: (_) =>
                          store.setNewArrivalsOnly(!store.onlyNewArrivals),
                    ),
                  ),
                  ...ChocolateCategory.values
                      .where((c) => c != ChocolateCategory.customCreations)
                      .map((cat) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.label),
                        selected: !store.onlyNewArrivals &&
                            store.selectedCategory == cat,
                        onSelected: (_) => store.setCategoryFilter(cat),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // New Arrivals Spotlight Section
          if (newArrivals.isNotEmpty &&
              store.searchQuery.trim().isEmpty &&
              !store.onlyNewArrivals &&
              store.selectedCategory == null) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ChocolettyColors.berrySeal,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'NEW ARRIVALS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Fresh From Our Chocolatier',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 215,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: newArrivals.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = newArrivals[index];
                    return _NewArrivalTile(
                      product: item,
                      onTap: () => _showProductDetailSheet(context, item),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 14)),
          ],

          // Catalog Grid Header
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Text(
                'Signature Collection',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ChocolettyColors.cocoaDark,
                ),
              ),
            ),
          ),

          if (products.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'No chocolates match your filter.',
                  style: TextStyle(color: ChocolettyColors.mutedText),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  final crossAxisCount = width >= 960
                      ? 3
                      : width >= 560
                          ? 2
                          : 1;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      mainAxisExtent: 342,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final product = products[index];
                        return _FlipkartStyleProductCard(
                          product: product,
                          isWishlisted: store.isWishlisted(product.id),
                          onToggleWishlist: () =>
                              store.toggleWishlist(product.id),
                          onInspect: () =>
                              _showProductDetailSheet(context, product),
                          onQuickAdd: () {
                            store.addProductToCart(product);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${product.name} added to bag'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        );
                      },
                      childCount: products.length,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _showProductDetailSheet(
    BuildContext context,
    ChocolateProduct product, {
    bool openIn360 = false,
  }) {
    SealType chosenSeal = product.defaultSeal;
    bool show360 = openIn360;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ChocolettyColors.creamCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final sealDelta =
                chosenSeal.extraPriceInr - product.defaultSeal.extraPriceInr;
            final unitPrice =
                product.priceInr + (sealDelta > 0 ? sealDelta : 0);

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.86,
              maxChildSize: 0.95,
              minChildSize: 0.55,
              builder: (context, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  children: [
                    Row(
                      children: [
                        if (product.isNewArrival) ...[
                          const StatusPill(
                            label: 'NEW ARRIVAL',
                            color: ChocolettyColors.berrySeal,
                          ),
                          const SizedBox(width: 8),
                        ],
                        CocoaSwatchBadge(cocoaBase: product.cocoaBase),
                        const Spacer(),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: false,
                              icon: Icon(Icons.photo_outlined, size: 16),
                              label: Text('Photo'),
                            ),
                            ButtonSegment(
                              value: true,
                              icon: Icon(Icons.threesixty_rounded, size: 16),
                              label: Text('360° 3D'),
                            ),
                          ],
                          selected: {show360},
                          onSelectionChanged: (set) {
                            setSheetState(() => show360 = set.first);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (show360)
                      Chocolate360Viewer(
                        title: product.name,
                        cocoaBase: product.cocoaBase,
                        sealType: chosenSeal,
                        imageAssetPath: product.imageAssetPath,
                      )
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: AspectRatio(
                          aspectRatio: 16 / 10,
                          child: _ProductImage(product: product),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ChocolettyColors.mintVerified,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                product.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.star_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${product.reviewCount} verified ratings',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: ChocolettyColors.mutedText,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${product.weightGrams}g',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: ChocolettyColors.cocoaDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatInr(unitPrice),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: ChocolettyColors.cocoaDark,
                          ),
                        ),
                        if (product.discountPercent > 0) ...[
                          const SizedBox(width: 10),
                          Text(
                            formatInr(product.mrpInr),
                            style: const TextStyle(
                              fontSize: 14,
                              decoration: TextDecoration.lineThrough,
                              color: ChocolettyColors.mutedText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${product.discountPercent}% off',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: ChocolettyColors.mintVerified,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      product.description,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: ChocolettyColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Select Sealing & Freshness Packaging',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SealType.values.map((seal) {
                        return ChoiceChip(
                          label: Text(seal.label),
                          selected: seal == chosenSeal,
                          onSelected: (_) {
                            setSheetState(() => chosenSeal = seal);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${chosenSeal.description} (${chosenSeal.freshnessDays}-day freshness lock)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: ChocolettyColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: product.stockUnits <= 0
                          ? null
                          : () {
                              store.addProductToCart(
                                product,
                                sealOverride: chosenSeal,
                              );
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Added ${product.name} (${chosenSeal.badgeText})',
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: Text('Add to Bag • ${formatInr(unitPrice)}'),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _BackgroundVideoHero extends StatelessWidget {
  const _BackgroundVideoHero({
    required this.heroVideo,
    required this.onToggleSound,
    required this.onOpenMaker,
  });

  final HeroVideoConfig heroVideo;
  final VoidCallback onToggleSound;
  final VoidCallback onOpenMaker;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ChocolettyColors.cocoaDark, ChocolettyColors.cocoaRich],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ChocolettyColors.caramelGold.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.play_circle_filled_rounded,
                      size: 14,
                      color: ChocolettyColors.goldHighlight,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'BG VIDEO: ${heroVideo.fileName ?? "Atelier Reel"}',
                      style: const TextStyle(
                        color: ChocolettyColors.goldHighlight,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton.filledTonal(
                tooltip: heroVideo.soundEnabled ? 'Mute Video' : 'Unmute Video',
                onPressed: onToggleSound,
                icon: Icon(
                  heroVideo.soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            heroVideo.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            heroVideo.subtitle,
            style: const TextStyle(
              color: Color(0xFFE7D6C5),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onOpenMaker,
                style: FilledButton.styleFrom(
                  backgroundColor: ChocolettyColors.caramelGold,
                  foregroundColor: ChocolettyColors.cocoaDark,
                ),
                icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                label: const Text('Craft Custom Bar'),
              ),
              OutlinedButton.icon(
                onPressed: onToggleSound,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                icon: Icon(
                  heroVideo.soundEnabled
                      ? Icons.graphic_eq_rounded
                      : Icons.volume_off_rounded,
                  size: 16,
                ),
                label: Text(
                  heroVideo.soundEnabled ? 'Sound ON' : 'Sound Muted',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NewArrivalTile extends StatelessWidget {
  const _NewArrivalTile({
    required this.product,
    required this.onTap,
  });

  final ChocolateProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _ProductImage(product: product),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: ChocolettyColors.berrySeal,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'NEW',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          formatInr(product.priceInr),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: ChocolettyColors.cocoaDark,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (product.discountPercent > 0)
                          Text(
                            '${product.discountPercent}% off',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: ChocolettyColors.mintVerified,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlipkartStyleProductCard extends StatelessWidget {
  const _FlipkartStyleProductCard({
    required this.product,
    required this.isWishlisted,
    required this.onToggleWishlist,
    required this.onInspect,
    required this.onQuickAdd,
  });

  final ChocolateProduct product;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback onInspect;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final outOfStock = product.stockUnits <= 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onInspect,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 152,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ProductImage(product: product),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Wrap(
                      spacing: 6,
                      children: [
                        if (product.isNewArrival)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ChocolettyColors.berrySeal,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'NEW ARRIVAL',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.threesixty_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                              SizedBox(width: 3),
                              Text(
                                '360°',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      onPressed: onToggleWishlist,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.88),
                      ),
                      icon: Icon(
                        isWishlisted
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isWishlisted
                            ? ChocolettyColors.berrySeal
                            : ChocolettyColors.cocoaDark,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: ChocolettyColors.mintVerified,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                product.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${product.reviewCount})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: ChocolettyColors.mutedText,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          product.defaultSeal.badgeText,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: ChocolettyColors.berrySeal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: ChocolettyColors.cocoaDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      product.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ChocolettyColors.mutedText,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  formatInr(product.priceInr),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: ChocolettyColors.cocoaDark,
                                  ),
                                ),
                                if (product.discountPercent > 0) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    formatInr(product.mrpInr),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      decoration: TextDecoration.lineThrough,
                                      color: ChocolettyColors.mutedText,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              outOfStock
                                  ? 'Fresh batch baking'
                                  : '${product.discountPercent}% off • Free Sealed Delivery',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: outOfStock
                                    ? ChocolettyColors.amberAlert
                                    : ChocolettyColors.mintVerified,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: outOfStock ? null : onQuickAdd,
                          child: Text(outOfStock ? 'Sold Out' : '+ Add'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.product});

  final ChocolateProduct product;

  @override
  Widget build(BuildContext context) {
    if (product.imageAssetPath != null) {
      return Image.asset(
        product.imageAssetPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackSwatch(),
      );
    }
    return _fallbackSwatch();
  }

  Widget _fallbackSwatch() {
    return Container(
      color: product.cocoaBase.color,
      child: Center(
        child: Icon(
          Icons.bakery_dining_rounded,
          size: 42,
          color: ChocolettyColors.goldHighlight.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}
