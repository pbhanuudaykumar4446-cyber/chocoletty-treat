import 'package:flutter/foundation.dart';

import '../data/seed_data.dart';
import '../models/chocolate_models.dart';

class ChocolettyStore extends ChangeNotifier {
  ChocolettyStore._({
    required HeroVideoConfig heroVideo,
    required List<ReelVideoItem> reels,
    required List<ChocolateProduct> products,
    required List<IngredientItem> ingredients,
    required List<ProductionBatch> batches,
    required List<ChocolateOrder> orders,
  })  : _heroVideo = heroVideo,
        _reels = reels,
        _products = products,
        _ingredients = ingredients,
        _batches = batches,
        _orders = orders;

  factory ChocolettyStore.seeded({DateTime? clock}) {
    final now = clock ?? DateTime.now();
    return ChocolettyStore._(
      heroVideo: ChocolettySeedData.heroVideo(now),
      reels: ChocolettySeedData.reels(),
      products: ChocolettySeedData.products(),
      ingredients: ChocolettySeedData.ingredients(),
      batches: ChocolettySeedData.batches(now),
      orders: ChocolettySeedData.orders(now),
    );
  }

  HeroVideoConfig _heroVideo;
  final List<ReelVideoItem> _reels;
  final List<ChocolateProduct> _products;
  final List<IngredientItem> _ingredients;
  final List<ProductionBatch> _batches;
  final List<ChocolateOrder> _orders;
  final List<SupportTicket> _supportTickets = [];
  final List<CartItem> _cart = [];
  final Set<String> _wishlistIds = {};

  int _orderSequence = 4020;
  int _batchSequence = 104;

  ChocolateCategory? _selectedCategory;
  bool _onlyNewArrivals = false;
  String _searchQuery = '';

  HeroVideoConfig get heroVideo => _heroVideo;
  List<ReelVideoItem> get reels => List.unmodifiable(_reels);
  List<ReelVideoItem> get activeReels =>
      _reels.where((r) => r.isActive).toList();
  List<ChocolateProduct> get products => List.unmodifiable(_products);
  List<IngredientItem> get ingredients => List.unmodifiable(_ingredients);
  List<ProductionBatch> get batches => List.unmodifiable(_batches);
  List<ChocolateOrder> get orders => List.unmodifiable(_orders);
  List<SupportTicket> get supportTickets => List.unmodifiable(_supportTickets);
  List<CartItem> get cart => List.unmodifiable(_cart);
  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);
  ChocolateCategory? get selectedCategory => _selectedCategory;
  bool get onlyNewArrivals => _onlyNewArrivals;
  String get searchQuery => _searchQuery;

  List<ChocolateProduct> get newArrivals => _products
      .where((p) => p.isAvailable && p.isNewArrival)
      .toList();

  List<ChocolateProduct> get filteredProducts {
    return _products.where((p) {
      if (!p.isAvailable) return false;
      if (_onlyNewArrivals && !p.isNewArrival) return false;
      final matchesCategory =
          _selectedCategory == null || p.category == _selectedCategory;
      final query = _searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.subtitle.toLowerCase().contains(query) ||
          p.cocoaBase.label.toLowerCase().contains(query) ||
          p.tastingNotes.any((n) => n.toLowerCase().contains(query));
      return matchesCategory && matchesQuery;
    }).toList();
  }

  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  int get cartCount =>
      _cart.fold<int>(0, (sum, item) => sum + item.quantity);

  double get cartSubtotalInr =>
      _cart.fold<double>(0, (sum, item) => sum + item.lineTotalInr);

  double get deliveryFeeInr =>
      cartSubtotalInr == 0 || cartSubtotalInr >= 999 ? 0 : 60;

  double get cartTotalInr => cartSubtotalInr + deliveryFeeInr;

  double get totalRevenueInr => _orders.fold<double>(
        0,
        (sum, o) => sum + o.totalInr,
      );

  int get activeBatchesCount => _batches
      .where((b) => b.stage != ProductionStage.packedForSale)
      .length;

  int get sealingQueueCount => _batches
      .where((b) =>
          b.stage == ProductionStage.foilSealingAndStamp ||
          b.stage == ProductionStage.qualityVerified)
      .length;

  int get pendingOrdersCount =>
      _orders.where((o) => o.stage != OrderStage.delivered).length;

  int get lowStockIngredientsCount =>
      _ingredients.where((i) => i.isLowStock).length;

  double get sealPassRatePercent {
    if (_batches.isEmpty) return 100;
    final passed = _batches.where((b) => b.sealIntegrityPassed).length;
    return (passed / _batches.length) * 100;
  }

  void setCategoryFilter(ChocolateCategory? category) {
    _selectedCategory = category;
    _onlyNewArrivals = false;
    notifyListeners();
  }

  void setNewArrivalsOnly(bool value) {
    _onlyNewArrivals = value;
    if (value) _selectedCategory = null;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleWishlist(String productId) {
    if (_wishlistIds.contains(productId)) {
      _wishlistIds.remove(productId);
    } else {
      _wishlistIds.add(productId);
    }
    notifyListeners();
  }

  void addReelVideo(ReelVideoItem reel) {
    _reels.add(reel);
    notifyListeners();
  }

  void removeReelVideo(String reelId) {
    _reels.removeWhere((r) => r.id == reelId);
    notifyListeners();
  }

  void toggleReelActive(String reelId) {
    final idx = _reels.indexWhere((r) => r.id == reelId);
    if (idx == -1) return;
    _reels[idx] = _reels[idx].copyWith(isActive: !_reels[idx].isActive);
    notifyListeners();
  }

  void updateHeroVideo({
    String? title,
    String? subtitle,
    String? videoSource,
    String? fileName,
    bool? soundEnabled,
    bool? isActive,
  }) {
    _heroVideo = _heroVideo.copyWith(
      title: title,
      subtitle: subtitle,
      videoSource: videoSource,
      fileName: fileName,
      soundEnabled: soundEnabled,
      isActive: isActive,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void toggleHeroVideoSound() {
    _heroVideo = _heroVideo.copyWith(
      soundEnabled: !_heroVideo.soundEnabled,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void addProductToCart(
    ChocolateProduct product, {
    SealType? sealOverride,
    int quantity = 1,
  }) {
    final seal = sealOverride ?? product.defaultSeal;
    final existingIdx = _cart.indexWhere(
      (item) => item.product?.id == product.id && item.sealType == seal,
    );
    if (existingIdx != -1) {
      final existing = _cart[existingIdx];
      _cart[existingIdx] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
    } else {
      _cart.add(
        CartItem(
          id: 'ci-${DateTime.now().microsecondsSinceEpoch}-${_cart.length}',
          product: product,
          sealType: seal,
          quantity: quantity,
        ),
      );
    }
    notifyListeners();
  }

  void addCustomCreationToCart(
    CustomChocolateSpec spec, {
    int quantity = 1,
  }) {
    _cart.add(
      CartItem(
        id: 'ci-custom-${DateTime.now().microsecondsSinceEpoch}',
        customSpec: spec,
        sealType: spec.sealType,
        quantity: quantity,
      ),
    );
    notifyListeners();
  }

  void updateCartQuantity(String cartItemId, int delta) {
    final index = _cart.indexWhere((item) => item.id == cartItemId);
    if (index == -1) return;
    final current = _cart[index];
    final nextQty = current.quantity + delta;
    if (nextQty <= 0) {
      _cart.removeAt(index);
    } else {
      _cart[index] = current.copyWith(quantity: nextQty);
    }
    notifyListeners();
  }

  void updateCartItemSeal(String cartItemId, SealType sealType) {
    final index = _cart.indexWhere((item) => item.id == cartItemId);
    if (index == -1) return;
    _cart[index] = _cart[index].copyWith(sealType: sealType);
    notifyListeners();
  }

  void removeFromCart(String cartItemId) {
    _cart.removeWhere((item) => item.id == cartItemId);
    notifyListeners();
  }

  ChocolateOrder placeOrder({
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    String paymentMethod = 'Razorpay UPI',
    String? paymentId,
  }) {
    if (_cart.isEmpty) {
      throw StateError('Cannot place an order with an empty cart.');
    }

    final now = DateTime.now();
    final orderNum = _orderSequence++;
    final orderCode = 'ORD-$orderNum';
    final sealPrefix = _cart.first.sealType.badgeText.split(' ').first;
    final sealCode = 'SEAL-$sealPrefix-$orderNum';

    final itemsSnapshot = List<CartItem>.from(_cart);
    final total = cartTotalInr;

    for (final item in itemsSnapshot) {
      if (item.product != null) {
        final prodIdx = _products.indexWhere((p) => p.id == item.product!.id);
        if (prodIdx != -1) {
          final current = _products[prodIdx];
          final updatedStock = (current.stockUnits - item.quantity).clamp(0, 9999);
          _products[prodIdx] = current.copyWith(stockUnits: updatedStock);
        }
      }
    }

    final batchId = 'batch-${_batchSequence++}';
    final batchCode = 'CT-${now.month.toString().padLeft(2, '0')}$orderNum';
    final primaryCustom = itemsSnapshot.where((i) => i.isCustom).firstOrNull;
    final primaryBase = primaryCustom?.customSpec?.cocoaBase ??
        itemsSnapshot.first.product!.cocoaBase;
    final primarySeal = itemsSnapshot.first.sealType;
    final recipeName = primaryCustom != null
        ? primaryCustom.customSpec!.title
        : itemsSnapshot.first.title;
    final totalUnits = itemsSnapshot.fold<int>(0, (sum, i) => sum + i.quantity);

    final newBatch = ProductionBatch(
      id: batchId,
      batchCode: batchCode,
      recipeName: recipeName,
      cocoaBase: primaryBase,
      targetUnits: totalUnits,
      completedUnits: 0,
      stage: ProductionStage.conchingAndTempering,
      sealType: primarySeal,
      temperTempC: primaryBase == CocoaBase.dark85 ? 31.8 : 31.2,
      moisturePercent: 0.7,
      sealIntegrityPassed: true,
      assignedChocolatier: 'Ananya Rao',
      linkedOrderCodes: [orderCode],
      startedAt: now,
      notes: primaryCustom?.customSpec?.customSealText.isNotEmpty == true
          ? 'Custom seal text: "${primaryCustom!.customSpec!.customSealText}"'
          : 'Auto-queued from customer order $orderCode',
    );
    _batches.insert(0, newBatch);

    final order = ChocolateOrder(
      id: 'ord-$orderNum',
      orderCode: orderCode,
      customerName: customerName.trim(),
      customerPhone: customerPhone.trim(),
      deliveryAddress: deliveryAddress.trim(),
      items: itemsSnapshot,
      totalInr: total,
      stage: OrderStage.placed,
      batchId: batchId,
      sealCode: sealCode,
      paymentMethod: paymentMethod,
      paymentId: paymentId ?? 'pay_Rzp$orderNum',
      createdAt: now,
      updatedAt: now,
      estimatedDelivery: now.add(const Duration(days: 1, hours: 6)),
    );

    _orders.insert(0, order);
    _cart.clear();
    notifyListeners();
    return order;
  }

  SupportTicket submitSupportTicket({
    required String topic,
    required String orderCode,
    required String message,
  }) {
    final ticket = SupportTicket(
      id: 'tkt-${DateTime.now().microsecondsSinceEpoch}',
      topic: topic,
      orderCode: orderCode.trim().isEmpty ? 'General' : orderCode.trim(),
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    _supportTickets.insert(0, ticket);
    notifyListeners();
    return ticket;
  }

  ProductionBatch createProductionBatch({
    required String recipeName,
    required CocoaBase cocoaBase,
    required int targetUnits,
    required SealType sealType,
    required String chocolatier,
    String notes = '',
  }) {
    final now = DateTime.now();
    final seq = _batchSequence++;
    final batch = ProductionBatch(
      id: 'batch-$seq',
      batchCode: 'CT-${now.day.toString().padLeft(2, '0')}-$seq',
      recipeName: recipeName.trim(),
      cocoaBase: cocoaBase,
      targetUnits: targetUnits,
      completedUnits: 0,
      stage: ProductionStage.beanRoasting,
      sealType: sealType,
      temperTempC: ProductionStage.beanRoasting.targetTempC,
      moisturePercent: 0.8,
      sealIntegrityPassed: true,
      assignedChocolatier: chocolatier.trim(),
      linkedOrderCodes: const [],
      startedAt: now,
      notes: notes.trim(),
    );

    _consumeIngredient('ing-1', targetUnits * 0.08);
    _consumeIngredient('ing-5', targetUnits * 0.05);

    _batches.insert(0, batch);
    notifyListeners();
    return batch;
  }

  void _consumeIngredient(String ingredientId, double amount) {
    final idx = _ingredients.indexWhere((i) => i.id == ingredientId);
    if (idx == -1) return;
    final current = _ingredients[idx];
    final nextQty = (current.stockQty - amount).clamp(0.0, 99999.0);
    _ingredients[idx] = current.copyWith(
      stockQty: double.parse(nextQty.toStringAsFixed(1)),
    );
  }

  void advanceBatchStage(String batchId) {
    final index = _batches.indexWhere((b) => b.id == batchId);
    if (index == -1) return;
    final current = _batches[index];
    final nextStage = current.stage.next;
    if (nextStage == null) return;

    final updated = current.copyWith(
      stage: nextStage,
      temperTempC: nextStage.targetTempC,
      completedUnits: nextStage.index >= ProductionStage.moldingAndFilling.index
          ? current.targetUnits
          : current.completedUnits,
    );
    _batches[index] = updated;

    final mappedOrderStage = _mapBatchStageToOrderStage(nextStage);
    for (var i = 0; i < _orders.length; i++) {
      final order = _orders[i];
      if (order.batchId == batchId ||
          updated.linkedOrderCodes.contains(order.orderCode)) {
        if (mappedOrderStage.index > order.stage.index) {
          _orders[i] = order.copyWith(
            stage: mappedOrderStage,
            updatedAt: DateTime.now(),
          );
        }
      }
    }

    notifyListeners();
  }

  OrderStage _mapBatchStageToOrderStage(ProductionStage stage) {
    switch (stage) {
      case ProductionStage.beanRoasting:
      case ProductionStage.conchingAndTempering:
      case ProductionStage.moldingAndFilling:
        return OrderStage.temperingAndMolding;
      case ProductionStage.coolingTunnel:
        return OrderStage.coolingAndSet;
      case ProductionStage.foilSealingAndStamp:
      case ProductionStage.qualityVerified:
        return OrderStage.foilSealingAndQA;
      case ProductionStage.packedForSale:
        return OrderStage.dispatched;
    }
  }

  void updateBatchQuality(
    String batchId, {
    double? temperTempC,
    double? moisturePercent,
    bool? sealIntegrityPassed,
    String? notes,
  }) {
    final index = _batches.indexWhere((b) => b.id == batchId);
    if (index == -1) return;
    _batches[index] = _batches[index].copyWith(
      temperTempC: temperTempC,
      moisturePercent: moisturePercent,
      sealIntegrityPassed: sealIntegrityPassed,
      notes: notes,
    );
    notifyListeners();
  }

  void advanceOrderStage(String orderId) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    final nextStage = _orders[index].stage.next;
    if (nextStage == null) return;
    _orders[index] = _orders[index].copyWith(
      stage: nextStage,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void addProduct(ChocolateProduct product) {
    _products.insert(0, product);
    notifyListeners();
  }

  void updateProduct(ChocolateProduct product) {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index == -1) {
      _products.insert(0, product);
    } else {
      _products[index] = product;
    }
    notifyListeners();
  }

  void deleteProduct(String productId) {
    _products.removeWhere((p) => p.id == productId);
    notifyListeners();
  }

  void toggleNewArrival(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;
    final current = _products[index];
    _products[index] = current.copyWith(isNewArrival: !current.isNewArrival);
    notifyListeners();
  }

  void updateProductStock(String productId, int delta) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;
    final current = _products[index];
    final nextStock = (current.stockUnits + delta).clamp(0, 9999);
    _products[index] = current.copyWith(stockUnits: nextStock);
    notifyListeners();
  }

  void toggleProductAvailability(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;
    final current = _products[index];
    _products[index] = current.copyWith(isAvailable: !current.isAvailable);
    notifyListeners();
  }

  void restockIngredient(String ingredientId, double addedQty) {
    final index = _ingredients.indexWhere((i) => i.id == ingredientId);
    if (index == -1) return;
    final current = _ingredients[index];
    _ingredients[index] = current.copyWith(
      stockQty: double.parse((current.stockQty + addedQty).toStringAsFixed(1)),
    );
    notifyListeners();
  }
}
