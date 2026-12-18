import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChocolettyStore', () {
    test('placing a custom chocolate order creates a linked production batch', () {
      final store = ChocolettyStore.seeded(
        clock: DateTime(2026, 12, 17, 11, 0),
      );
      final initialBatchCount = store.batches.length;
      final initialOrderCount = store.orders.length;

      const customBar = CustomChocolateSpec(
        id: 'custom-test-1',
        title: 'Dark Hazelnut Special',
        cocoaBase: CocoaBase.dark70,
        toppings: ['Roasted Hazelnuts', 'Sea Salt Flakes'],
        filling: 'Salted Caramel Ganache',
        weightGrams: 150,
        sealType: SealType.waxRibbon,
        customSealText: 'TEST SEAL',
      );

      store.addCustomCreationToCart(customBar, quantity: 2);
      expect(store.cartCount, 2);

      final order = store.placeOrder(
        customerName: 'Aarav',
        customerPhone: '9876543210',
        deliveryAddress: '12 Jubilee Hills, Hyderabad',
      );

      expect(store.orders.length, initialOrderCount + 1);
      expect(store.batches.length, initialBatchCount + 1);
      expect(store.cart, isEmpty);
      expect(order.batchId, isNotNull);
      expect(order.sealCode, startsWith('SEAL-'));
    });

    test('advancing batch to foil sealing syncs linked order stage', () {
      final store = ChocolettyStore.seeded(
        clock: DateTime(2026, 12, 17, 11, 0),
      );
      store.advanceBatchStage('batch-102');
      store.advanceBatchStage('batch-102');
      store.advanceBatchStage('batch-102');

      final batch = store.batches.firstWhere((b) => b.id == 'batch-102');
      final linkedOrder =
          store.orders.firstWhere((o) => o.orderCode == 'ORD-4019');

      expect(batch.stage, ProductionStage.foilSealingAndStamp);
      expect(linkedOrder.stage, OrderStage.foilSealingAndQA);
    });

    test('admin can publish background video with sound and add New Arrival', () {
      final store = ChocolettyStore.seeded(
        clock: DateTime(2026, 12, 17, 11, 0),
      );
      store.updateHeroVideo(
        fileName: 'diwali_promo.mp4',
        title: 'Festive Belgian Collection',
        soundEnabled: true,
        isActive: true,
      );
      expect(store.heroVideo.fileName, 'diwali_promo.mp4');
      expect(store.heroVideo.soundEnabled, isTrue);

      final beforeNewCount = store.newArrivals.length;
      store.updateProduct(
        const ChocolateProduct(
          id: 'prod-new-1',
          name: 'Saffron Pistachio Truffle Bar',
          subtitle: 'Kashmiri saffron • Gold foil',
          description: 'Luxury festive edition.',
          category: ChocolateCategory.signatureBars,
          cocoaBase: CocoaBase.caramelGold,
          priceInr: 450,
          mrpInr: 550,
          weightGrams: 120,
          defaultSeal: SealType.goldFoil,
          tastingNotes: ['Saffron', 'Pistachio'],
          stockUnits: 20,
          isNewArrival: true,
        ),
      );
      expect(store.newArrivals.length, beforeNewCount + 1);
      expect(store.newArrivals.first.discountPercent, 18);
    });
  });
}
