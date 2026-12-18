import 'package:flutter/material.dart';

enum CocoaBase {
  dark70(
    label: '70% Single-Origin Dark',
    cocoaPercent: 70,
    basePriceInr: 240,
    tastingNote: 'Roasted espresso, dried cherry, deep cacao',
    colorValue: 0xFF3A1F16,
  ),
  dark85(
    label: '85% Intense Madagascar',
    cocoaPercent: 85,
    basePriceInr: 280,
    tastingNote: 'Bold dark cacao, citrus zest, smoky finish',
    colorValue: 0xFF24120C,
  ),
  milkCream(
    label: '45% Velvety Milk',
    cocoaPercent: 45,
    basePriceInr: 210,
    tastingNote: 'Caramelized milk, toasted malt, silky finish',
    colorValue: 0xFF6B3E26,
  ),
  caramelGold(
    label: '38% Blonde Caramelized',
    cocoaPercent: 38,
    basePriceInr: 260,
    tastingNote: 'Salted butterscotch, biscuit, warm vanilla',
    colorValue: 0xFFC68B45,
  ),
  rubyBerry(
    label: '47% Ruby Berry Cacao',
    cocoaPercent: 47,
    basePriceInr: 295,
    tastingNote: 'Tart raspberry, hibiscus, crisp fruity snap',
    colorValue: 0xFFA34358,
  ),
  whiteVanilla(
    label: '34% Ivory Bean White',
    cocoaPercent: 34,
    basePriceInr: 225,
    tastingNote: 'Madagascar vanilla bean, sweet cream, cocoa butter',
    colorValue: 0xFFEAD7BE,
  );

  const CocoaBase({
    required this.label,
    required this.cocoaPercent,
    required this.basePriceInr,
    required this.tastingNote,
    required this.colorValue,
  });

  final String label;
  final int cocoaPercent;
  final double basePriceInr;
  final String tastingNote;
  final int colorValue;

  Color get color => Color(colorValue);
}

enum SealType {
  goldFoil(
    label: 'Gold Foil + Tamper Seal',
    extraPriceInr: 40,
    freshnessDays: 45,
    description: 'Hermetic golden inner foil with embossed Chocoletty seal.',
    badgeText: 'GOLD FOIL',
  ),
  waxRibbon(
    label: 'Artisan Wax & Ribbon Seal',
    extraPriceInr: 85,
    freshnessDays: 30,
    description: 'Hand-stamped cocoa wax crest on textured gift sleeve.',
    badgeText: 'WAX SEAL',
  ),
  matteKraft(
    label: 'Eco Heat-Sealed Kraft',
    extraPriceInr: 25,
    freshnessDays: 35,
    description: 'Moisture-locked biodegradable pouch with batch code.',
    badgeText: 'ECO SEAL',
  ),
  velvetGiftBox(
    label: 'Velvet Magnet Gift Box',
    extraPriceInr: 150,
    freshnessDays: 60,
    description: 'Rigid keepsake box with dual foil tray & gold seal band.',
    badgeText: 'LUXURY BOX',
  ),
  airtightTin(
    label: 'Nitrogen-Flushed Tin',
    extraPriceInr: 120,
    freshnessDays: 90,
    description: 'Airtight brushed cocoa tin preserving peak temper snap.',
    badgeText: 'AIRTIGHT TIN',
  );

  const SealType({
    required this.label,
    required this.extraPriceInr,
    required this.freshnessDays,
    required this.description,
    required this.badgeText,
  });

  final String label;
  final double extraPriceInr;
  final int freshnessDays;
  final String description;
  final String badgeText;
}

enum ChocolateCategory {
  signatureBars('Signature Bars'),
  truffleBoxes('Truffle Boxes'),
  customCreations('Custom Bars'),
  giftHampers('Gift Hampers');

  const ChocolateCategory(this.label);
  final String label;
}

enum OrderStage {
  placed(
    label: 'Order Confirmed',
    customerMessage: 'Queued for small-batch chocolatier crafting.',
    stepIndex: 0,
  ),
  temperingAndMolding(
    label: 'Tempering & Molding',
    customerMessage: 'Cacao is being tempered at 31.5°C and poured into molds.',
    stepIndex: 1,
  ),
  coolingAndSet(
    label: 'Cooling & Unmolding',
    customerMessage: 'Resting in our controlled 14°C cooling tunnel for crisp snap.',
    stepIndex: 2,
  ),
  foilSealingAndQA(
    label: 'Foil Sealing & QA',
    customerMessage: 'Vacuum-wrapped, tamper-sealed, and inspected for gloss & seal.',
    stepIndex: 3,
  ),
  dispatched(
    label: 'Cold-Pack Dispatched',
    customerMessage: 'Packed with insulated gel sleeve and out for delivery.',
    stepIndex: 4,
  ),
  delivered(
    label: 'Delivered',
    customerMessage: 'Delivered fresh with verified Chocoletty seal.',
    stepIndex: 5,
  );

  const OrderStage({
    required this.label,
    required this.customerMessage,
    required this.stepIndex,
  });

  final String label;
  final String customerMessage;
  final int stepIndex;

  OrderStage? get next {
    final values = OrderStage.values;
    if (index + 1 < values.length) return values[index + 1];
    return null;
  }
}

enum ProductionStage {
  beanRoasting(
    label: 'Bean Roasting',
    shortLabel: 'Roasting',
    targetTempC: 125.0,
    durationMinutes: 35,
  ),
  conchingAndTempering(
    label: 'Conching & Tempering',
    shortLabel: 'Tempering',
    targetTempC: 31.5,
    durationMinutes: 45,
  ),
  moldingAndFilling(
    label: 'Molding & Inclusions',
    shortLabel: 'Molding',
    targetTempC: 29.0,
    durationMinutes: 20,
  ),
  coolingTunnel(
    label: 'Cooling Tunnel',
    shortLabel: 'Cooling',
    targetTempC: 14.0,
    durationMinutes: 30,
  ),
  foilSealingAndStamp(
    label: 'Foil Sealing & Stamp',
    shortLabel: 'Sealing',
    targetTempC: 18.0,
    durationMinutes: 25,
  ),
  qualityVerified(
    label: 'Seal Integrity QA',
    shortLabel: 'QA Check',
    targetTempC: 18.0,
    durationMinutes: 10,
  ),
  packedForSale(
    label: 'Sealed & Ready',
    shortLabel: 'Ready',
    targetTempC: 17.5,
    durationMinutes: 15,
  );

  const ProductionStage({
    required this.label,
    required this.shortLabel,
    required this.targetTempC,
    required this.durationMinutes,
  });

  final String label;
  final String shortLabel;
  final double targetTempC;
  final int durationMinutes;

  ProductionStage? get next {
    final values = ProductionStage.values;
    if (index + 1 < values.length) return values[index + 1];
    return null;
  }
}

class ReelVideoItem {
  const ReelVideoItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.fileName,
    this.videoSource,
    this.soundEnabled = true,
    this.isActive = true,
  });

  final String id;
  final String title;
  final String subtitle;
  final String fileName;
  final String? videoSource;
  final bool soundEnabled;
  final bool isActive;

  ReelVideoItem copyWith({
    String? title,
    String? subtitle,
    String? fileName,
    String? videoSource,
    bool? soundEnabled,
    bool? isActive,
  }) {
    return ReelVideoItem(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      fileName: fileName ?? this.fileName,
      videoSource: videoSource ?? this.videoSource,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      isActive: isActive ?? this.isActive,
    );
  }
}

class HeroVideoConfig {
  const HeroVideoConfig({
    required this.title,
    required this.subtitle,
    this.videoSource,
    this.fileName,
    this.soundEnabled = true,
    this.isActive = true,
    required this.updatedAt,
  });

  final String title;
  final String subtitle;
  final String? videoSource;
  final String? fileName;
  final bool soundEnabled;
  final bool isActive;
  final DateTime updatedAt;

  bool get hasVideo => videoSource != null && videoSource!.isNotEmpty;

  HeroVideoConfig copyWith({
    String? title,
    String? subtitle,
    String? videoSource,
    String? fileName,
    bool? soundEnabled,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return HeroVideoConfig(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      videoSource: videoSource ?? this.videoSource,
      fileName: fileName ?? this.fileName,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ChocolateProduct {
  const ChocolateProduct({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.category,
    required this.cocoaBase,
    required this.priceInr,
    required this.mrpInr,
    required this.weightGrams,
    required this.defaultSeal,
    required this.tastingNotes,
    required this.stockUnits,
    this.imageAssetPath,
    this.galleryAssets = const [],
    this.productVideoFileName,
    this.productVideoSource,
    this.imageUrl,
    this.rating = 4.8,
    this.reviewCount = 120,
    this.isNewArrival = false,
    this.isFeatured = false,
    this.isAvailable = true,
    this.supports360View = true,
  });

  final String id;
  final String name;
  final String subtitle;
  final String description;
  final ChocolateCategory category;
  final CocoaBase cocoaBase;
  final double priceInr;
  final double mrpInr;
  final int weightGrams;
  final SealType defaultSeal;
  final List<String> tastingNotes;
  final int stockUnits;
  final String? imageAssetPath;
  final List<String> galleryAssets;
  final String? productVideoFileName;
  final String? productVideoSource;
  final String? imageUrl;
  final double rating;
  final int reviewCount;
  final bool isNewArrival;
  final bool isFeatured;
  final bool isAvailable;
  final bool supports360View;

  List<String> get allImages {
    final list = <String>[];
    if (imageAssetPath != null) list.add(imageAssetPath!);
    for (final g in galleryAssets) {
      if (!list.contains(g)) list.add(g);
    }
    return list;
  }

  int get discountPercent {
    if (mrpInr <= priceInr || mrpInr <= 0) return 0;
    return (((mrpInr - priceInr) / mrpInr) * 100).round();
  }

  ChocolateProduct copyWith({
    String? name,
    String? subtitle,
    String? description,
    ChocolateCategory? category,
    CocoaBase? cocoaBase,
    double? priceInr,
    double? mrpInr,
    int? weightGrams,
    SealType? defaultSeal,
    List<String>? tastingNotes,
    int? stockUnits,
    String? imageAssetPath,
    List<String>? galleryAssets,
    String? productVideoFileName,
    String? productVideoSource,
    String? imageUrl,
    double? rating,
    int? reviewCount,
    bool? isNewArrival,
    bool? isFeatured,
    bool? isAvailable,
    bool? supports360View,
  }) {
    return ChocolateProduct(
      id: id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      category: category ?? this.category,
      cocoaBase: cocoaBase ?? this.cocoaBase,
      priceInr: priceInr ?? this.priceInr,
      mrpInr: mrpInr ?? this.mrpInr,
      weightGrams: weightGrams ?? this.weightGrams,
      defaultSeal: defaultSeal ?? this.defaultSeal,
      tastingNotes: tastingNotes ?? this.tastingNotes,
      stockUnits: stockUnits ?? this.stockUnits,
      imageAssetPath: imageAssetPath ?? this.imageAssetPath,
      galleryAssets: galleryAssets ?? this.galleryAssets,
      productVideoFileName: productVideoFileName ?? this.productVideoFileName,
      productVideoSource: productVideoSource ?? this.productVideoSource,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isNewArrival: isNewArrival ?? this.isNewArrival,
      isFeatured: isFeatured ?? this.isFeatured,
      isAvailable: isAvailable ?? this.isAvailable,
      supports360View: supports360View ?? this.supports360View,
    );
  }
}

class CustomChocolateSpec {
  const CustomChocolateSpec({
    required this.id,
    required this.title,
    required this.cocoaBase,
    required this.toppings,
    required this.filling,
    required this.weightGrams,
    required this.sealType,
    this.customSealText = 'CRAFTED FOR YOU',
    this.giftNote = '',
  });

  final String id;
  final String title;
  final CocoaBase cocoaBase;
  final List<String> toppings;
  final String filling;
  final int weightGrams;
  final SealType sealType;
  final String customSealText;
  final String giftNote;

  static const Map<String, double> toppingPricesInr = {
    'Roasted Hazelnuts': 45,
    'Pistachio Brittle': 55,
    'Sea Salt Flakes': 20,
    'Freeze-Dried Raspberry': 50,
    'Caramelized Almonds': 40,
    'Espresso Cacao Nibs': 35,
    'Edible Gold Leaf': 90,
    'Toasted Coconut': 30,
  };

  static const Map<String, double> fillingPricesInr = {
    'Solid Tempered Bar': 0,
    'Salted Caramel Ganache': 60,
    'Hazelnut Praline Silk': 75,
    'Dark Espresso Truffle': 65,
    'Berry Compote Core': 55,
  };

  double get weightMultiplier {
    switch (weightGrams) {
      case 150:
        return 1.35;
      case 250:
        return 2.05;
      case 100:
      default:
        return 1.0;
    }
  }

  double get unitPriceInr {
    final toppingsTotal = toppings.fold<double>(
      0,
      (sum, item) => sum + (toppingPricesInr[item] ?? 35),
    );
    final fillingCost = fillingPricesInr[filling] ?? 0;
    final craftFee = (cocoaBase.basePriceInr * weightMultiplier) +
        toppingsTotal +
        fillingCost +
        sealType.extraPriceInr;
    return craftFee.roundToDouble();
  }
}

class CartItem {
  const CartItem({
    required this.id,
    this.product,
    this.customSpec,
    required this.sealType,
    required this.quantity,
  }) : assert(product != null || customSpec != null);

  final String id;
  final ChocolateProduct? product;
  final CustomChocolateSpec? customSpec;
  final SealType sealType;
  final int quantity;

  bool get isCustom => customSpec != null;

  String get title =>
      customSpec != null ? customSpec!.title : product!.name;

  String get subtitle {
    if (customSpec != null) {
      final toppingsLabel = customSpec!.toppings.isEmpty
          ? 'Pure Bar'
          : customSpec!.toppings.join(', ');
      return '${customSpec!.cocoaBase.label} • ${customSpec!.weightGrams}g • $toppingsLabel';
    }
    return '${product!.weightGrams}g • ${sealType.badgeText}';
  }

  double get unitPriceInr {
    if (customSpec != null) return customSpec!.unitPriceInr;
    final sealDelta =
        sealType.extraPriceInr - product!.defaultSeal.extraPriceInr;
    final adjusted = product!.priceInr + (sealDelta > 0 ? sealDelta : 0);
    return adjusted.roundToDouble();
  }

  double get lineTotalInr => unitPriceInr * quantity;

  CartItem copyWith({
    SealType? sealType,
    int? quantity,
  }) {
    return CartItem(
      id: id,
      product: product,
      customSpec: customSpec,
      sealType: sealType ?? this.sealType,
      quantity: quantity ?? this.quantity,
    );
  }
}

class ChocolateOrder {
  const ChocolateOrder({
    required this.id,
    required this.orderCode,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.items,
    required this.totalInr,
    required this.stage,
    required this.sealCode,
    required this.createdAt,
    required this.updatedAt,
    required this.estimatedDelivery,
    this.paymentMethod = 'Razorpay UPI',
    this.paymentId,
    this.batchId,
  });

  final String id;
  final String orderCode;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final List<CartItem> items;
  final double totalInr;
  final OrderStage stage;
  final String? batchId;
  final String sealCode;
  final String paymentMethod;
  final String? paymentId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime estimatedDelivery;

  int get totalUnits =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  bool get hasCustomCreation => items.any((item) => item.isCustom);

  ChocolateOrder copyWith({
    OrderStage? stage,
    String? batchId,
    DateTime? updatedAt,
  }) {
    return ChocolateOrder(
      id: id,
      orderCode: orderCode,
      customerName: customerName,
      customerPhone: customerPhone,
      deliveryAddress: deliveryAddress,
      items: items,
      totalInr: totalInr,
      stage: stage ?? this.stage,
      batchId: batchId ?? this.batchId,
      sealCode: sealCode,
      paymentMethod: paymentMethod,
      paymentId: paymentId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      estimatedDelivery: estimatedDelivery,
    );
  }
}

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.topic,
    required this.orderCode,
    required this.message,
    required this.createdAt,
    this.status = 'Open',
  });

  final String id;
  final String topic;
  final String orderCode;
  final String message;
  final DateTime createdAt;
  final String status;
}

class ProductionBatch {
  const ProductionBatch({
    required this.id,
    required this.batchCode,
    required this.recipeName,
    required this.cocoaBase,
    required this.targetUnits,
    required this.completedUnits,
    required this.stage,
    required this.sealType,
    required this.temperTempC,
    required this.moisturePercent,
    required this.sealIntegrityPassed,
    required this.assignedChocolatier,
    required this.linkedOrderCodes,
    required this.startedAt,
    this.notes = '',
  });

  final String id;
  final String batchCode;
  final String recipeName;
  final CocoaBase cocoaBase;
  final int targetUnits;
  final int completedUnits;
  final ProductionStage stage;
  final SealType sealType;
  final double temperTempC;
  final double moisturePercent;
  final bool sealIntegrityPassed;
  final String assignedChocolatier;
  final List<String> linkedOrderCodes;
  final DateTime startedAt;
  final String notes;

  double get progress =>
      (stage.index + 1) / ProductionStage.values.length;

  ProductionBatch copyWith({
    int? completedUnits,
    ProductionStage? stage,
    SealType? sealType,
    double? temperTempC,
    double? moisturePercent,
    bool? sealIntegrityPassed,
    String? assignedChocolatier,
    List<String>? linkedOrderCodes,
    String? notes,
  }) {
    return ProductionBatch(
      id: id,
      batchCode: batchCode,
      recipeName: recipeName,
      cocoaBase: cocoaBase,
      targetUnits: targetUnits,
      completedUnits: completedUnits ?? this.completedUnits,
      stage: stage ?? this.stage,
      sealType: sealType ?? this.sealType,
      temperTempC: temperTempC ?? this.temperTempC,
      moisturePercent: moisturePercent ?? this.moisturePercent,
      sealIntegrityPassed: sealIntegrityPassed ?? this.sealIntegrityPassed,
      assignedChocolatier: assignedChocolatier ?? this.assignedChocolatier,
      linkedOrderCodes: linkedOrderCodes ?? this.linkedOrderCodes,
      startedAt: startedAt,
      notes: notes ?? this.notes,
    );
  }
}

class IngredientItem {
  const IngredientItem({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.stockQty,
    required this.reorderLevel,
    required this.costPerUnitInr,
    required this.supplier,
  });

  final String id;
  final String name;
  final String category;
  final String unit;
  final double stockQty;
  final double reorderLevel;
  final double costPerUnitInr;
  final String supplier;

  bool get isLowStock => stockQty <= reorderLevel;

  IngredientItem copyWith({double? stockQty}) {
    return IngredientItem(
      id: id,
      name: name,
      category: category,
      unit: unit,
      stockQty: stockQty ?? this.stockQty,
      reorderLevel: reorderLevel,
      costPerUnitInr: costPerUnitInr,
      supplier: supplier,
    );
  }
}
