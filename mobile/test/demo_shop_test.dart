import 'package:flutter_test/flutter_test.dart';
import 'package:respawn/models/shop_models.dart';
import 'package:respawn/repositories/demo_data.dart';
import 'package:respawn/repositories/demo_shop.dart';
import 'package:respawn/repositories/shop_repositories.dart';
import 'package:respawn/screens/checkout_screens.dart';

void main() {
  test(
    'guest and buyer cannot use admin operations or access another cart',
    () async {
      final shop = DemoShop();
      await expectLater(shop.fetchUsers(), throwsA(isA<ShopException>()));
      final account = await shop.signIn(demoBuyerCode);
      await expectLater(
        shop.fetchCart(demoAdmin.id),
        throwsA(isA<ShopException>()),
      );
      await expectLater(
        shop.updateOffer('glide-m', 1, 1),
        throwsA(isA<ShopException>()),
      );
      await shop.setFavorite(account.id, 'glide-m', true);
      await shop.signOut();
      final registered = await shop.register('Igrač', 'igrac@example.test');
      expect(await shop.fetchFavorites(registered.id), isEmpty);
      expect(await shop.fetchOrders(registered.id), isEmpty);
      await shop.signOut();
      expect((await shop.signIn('igrac@example.test')).role, UserRole.customer);
    },
  );

  test(
    'quantity is limited and rejected order preserves the cart; one checkout consumes it',
    () async {
      final shop = DemoShop();
      final account = await shop.signIn(demoBuyerCode);
      await expectLater(
        shop.setQuantity(account.id, 'echo-frost', 1),
        throwsA(isA<ShopException>()),
      );
      await shop.setQuantity(account.id, 'nova-tkl', 2);
      await expectLater(
        shop.placeOrder(
          account.id,
          sampleDelivery,
          100,
          PaymentMethod.cashOnDelivery,
        ),
        throwsA(isA<ShopException>()),
      );
      expect((await shop.fetchCart(account.id)).single.quantity, 2);
      final order = await shop.placeOrder(
        account.id,
        sampleDelivery,
        2 * 1299000,
        PaymentMethod.cashOnDelivery,
      );
      expect(order.totalMinor, 2598000);
      expect(order.items.single.quantity, 2);
      expect(await shop.fetchCart(account.id), isEmpty);
      await expectLater(
        shop.placeOrder(
          account.id,
          sampleDelivery,
          2598000,
          PaymentMethod.cashOnDelivery,
        ),
        throwsA(isA<ShopException>()),
      );
      expect(
        (await shop.fetchOrders(
          account.id,
        )).where((entry) => entry.id == order.id),
        hasLength(1),
      );
      expect((await shop.fetchCatalog()).products.first.stock, 6);
    },
  );

  test(
    'delivery validators accept sample data and reject malformed information',
    () {
      expect(validateDeliveryName(sampleDelivery.fullName), isNull);
      expect(validateDeliveryName('Kupac'), isNotNull);
      expect(validateDeliveryPhone(sampleDelivery.phone), isNull);
      expect(validateDeliveryPhone('12-ABC'), isNotNull);
      expect(validatePostalCode(sampleDelivery.postalCode), isNull);
      expect(validatePostalCode('21O00'), isNotNull);
    },
  );
}
