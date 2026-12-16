import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shop_navigation.dart';
import '../models/shop_models.dart';
import '../providers/shop_provider.dart';
import '../repositories/demo_data.dart';
import '../widgets/empty_state.dart';
import '../widgets/shop_widgets.dart';
import 'catalog_screens.dart';
import 'profile_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  Future<void> _setQuantity(BuildContext context, String id, int value) async {
    final shop = context.read<ShopProvider>();
    await shop.setQuantity(id, value);
    final error = shop.actionError;
    if (context.mounted && error != null) {
      showShopMessage(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopList(
      key: const PageStorageKey('cart'),
      children: [
        const SectionHeading('Tvoja korpa'),
        const SizedBox(height: 12),
        if (!shop.isCustomer)
          EmptyState(
            icon: Icons.shopping_bag_outlined,
            title: shop.isAdmin ? 'Korpa kupca' : 'Prijavi se za korpu',
            message: shop.isAdmin
                ? 'Za kupovinu se odjavi i prijavi kao kupac.'
                : 'Prijavi se kao kupac da dodaš proizvode u korpu.',
            actionLabel: shop.isAdmin ? null : 'Prijava',
            onAction: () => requireCustomer(context),
          )
        else if (shop.accountError case final String error)
          ShopError(message: error, retry: shop.retryAccount)
        else if (shop.catalogLoading)
          const ShopLoading()
        else if (shop.catalogError case final String error)
          ShopError(message: error, retry: shop.loadCatalog)
        else if (shop.cartCount == 0)
          EmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'Korpa je prazna',
            message: 'Istraži ponudu i dodaj opremu koju želiš.',
            actionLabel: 'Istraži ponudu',
            onAction: onBrowse,
          )
        else ...[
          for (final line in shop.cartLines)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CartRow(
                line: line,
                change: shop.busy
                    ? null
                    : (value) => _setQuantity(context, line.product.id, value),
              ),
            ),
          for (final line in shop.missingCartItems)
            ListTile(
              title: const Text('Proizvod više nije u ponudi'),
              trailing: IconButton(
                tooltip: 'Ukloni stavku',
                onPressed: shop.busy
                    ? null
                    : () => _setQuantity(context, line.productId, 0),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ),
          const SizedBox(height: 8),
          ShopPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Ukupno za proizvode'),
                const SizedBox(height: 4),
                PriceText(shop.totalMinor, large: true),
                const SizedBox(height: 8),
                const Text('Dostava je besplatna.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: shop.canCheckout && !shop.busy
                ? () => openShopPage<void>(context, const DeliveryScreen())
                : null,
            icon: const Icon(Icons.local_shipping_outlined),
            label: const Text('Nastavi na dostavu'),
          ),
        ],
      ],
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.line, required this.change});

  final CartLine line;
  final ValueChanged<int>? change;

  @override
  Widget build(BuildContext context) => ShopPanel(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 58,
                height: 58,
                child: ProductImage(line.product),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => openShopPage<void>(
                      context,
                      ProductScreen(productId: line.product.id),
                    ),
                    child: Text(
                      line.product.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text('${priceLabel(line.product.priceMinor)} po komadu'),
                  if (!line.available)
                    Text(
                      'Dostupno: ${line.product.stock}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Ukloni ${line.product.name}',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: change == null ? null : () => change!(0),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            QuantitySelector(
              quantity: line.quantity,
              maximum: line.product.stock,
              onChanged: change,
            ),
            PriceText(line.subtotalMinor),
          ],
        ),
      ],
    ),
  );
}

String? validateDeliveryName(String? input) =>
    (input ?? '')
            .trim()
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .length <
        2
    ? 'Unesi ime i prezime.'
    : null;

String? validateDeliveryPhone(String? input) {
  final phone = (input ?? '').trim().replaceAll(RegExp(r'[\s()/\-]'), '');
  return RegExp(r'^\+?[0-9]{8,15}$').hasMatch(phone)
      ? null
      : 'Unesi ispravan broj telefona.';
}

String? validatePostalCode(String? input) =>
    RegExp(r'^[0-9]{5}$').hasMatch((input ?? '').trim())
    ? null
    : 'Unesi pet cifara.';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _postal = TextEditingController();
  bool _visitingPayment = false;

  @override
  void dispose() {
    for (final controller in [_name, _phone, _street, _city, _postal]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _fillDemo() {
    _name.text = sampleDelivery.fullName;
    _phone.text = sampleDelivery.phone;
    _street.text = sampleDelivery.street;
    _city.text = sampleDelivery.city;
    _postal.text = sampleDelivery.postalCode;
  }

  Future<void> _continue() async {
    if (_visitingPayment || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final address = DeliveryAddress(
      fullName: _name.text.trim(),
      phone: _phone.text.trim(),
      street: _street.text.trim(),
      city: _city.text.trim(),
      postalCode: _postal.text.trim(),
    );
    _visitingPayment = true;
    final order = await openShopPage<ShopOrder>(
      context,
      PaymentScreen(delivery: address),
    );
    _visitingPayment = false;
    if (!mounted || order == null) return;
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(builder: (_) => _OrderConfirmation(order: order)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopScaffold(
      title: 'Dostava',
      body: ShopList(
        children: [
          if (!shop.canCheckout)
            const EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Proveri korpu',
              message: 'Vrati se u korpu i proveri proizvode i količine.',
            )
          else ...[
            const SectionHeading('Podaci za dostavu'),
            const SizedBox(height: 6),
            const Text('Koristi izmišljene podatke za probnu porudžbinu.'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _fillDemo,
                icon: const Icon(Icons.auto_fix_high_rounded),
                label: const Text('Popuni primerom adrese'),
              ),
            ),
            const SizedBox(height: 8),
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShopField(
                    label: 'Ime i prezime',
                    controller: _name,
                    validator: validateDeliveryName,
                  ),
                  const SizedBox(height: 12),
                  ShopField(
                    label: 'Telefon',
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    validator: validateDeliveryPhone,
                  ),
                  const SizedBox(height: 12),
                  ShopField(
                    label: 'Ulica i broj',
                    controller: _street,
                    validator: (value) => (value ?? '').trim().length < 3
                        ? 'Unesi ulicu i broj.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  ShopField(
                    label: 'Grad',
                    controller: _city,
                    validator: (value) => (value ?? '').trim().length < 2
                        ? 'Unesi naziv grada.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  ShopField(
                    label: 'Poštanski broj',
                    controller: _postal,
                    keyboardType: TextInputType.number,
                    validator: validatePostalCode,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _continue,
                    child: const Text('Nastavi na plaćanje'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.delivery});

  final DeliveryAddress delivery;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _method = PaymentMethod.cashOnDelivery;
  bool _navigating = false;
  String? _error;

  Future<void> _submit() async {
    if (_navigating) return;
    final shop = context.read<ShopProvider>();
    final expectedTotal = shop.totalMinor;
    if (_method == PaymentMethod.stripeTest) {
      _navigating = true;
      final approved = await openShopPage<bool>(context, const _CardDemo());
      _navigating = false;
      if (!mounted || approved == null) return;
      if (!approved) {
        setState(() {
          _method = PaymentMethod.cashOnDelivery;
          _error = null;
        });
        return;
      }
    }
    final order = await shop.placeOrder(
      widget.delivery,
      expectedTotal,
      _method,
    );
    if (!mounted) return;
    if (order != null) {
      Navigator.of(context).pop(order);
    } else {
      setState(() => _error = shop.actionError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return PopScope<ShopOrder>(
      canPop: !shop.busy,
      child: ShopScaffold(
        title: 'Plaćanje',
        body: ShopList(
          children: [
            const SectionHeading('Način plaćanja'),
            const SizedBox(height: 12),
            RadioGroup<PaymentMethod>(
              groupValue: _method,
              onChanged: (method) {
                if (method != null && !shop.busy) {
                  setState(() {
                    _method = method;
                    _error = null;
                  });
                }
              },
              child: ShopPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    RadioListTile<PaymentMethod>(
                      enabled: !shop.busy,
                      value: PaymentMethod.cashOnDelivery,
                      secondary: const Icon(Icons.payments_outlined),
                      title: const Text('Pouzećem'),
                      subtitle: const Text('Probna porudžbina bez isporuke'),
                    ),
                    const Divider(height: 1),
                    RadioListTile<PaymentMethod>(
                      enabled: !shop.busy,
                      value: PaymentMethod.stripeTest,
                      secondary: const Icon(Icons.credit_card_rounded),
                      title: const Text('Karticom · Stripe'),
                      subtitle: const Text('Simulacija bez naplate'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ShopPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Ukupno sa dostavom'),
                  const SizedBox(height: 4),
                  PriceText(shop.totalMinor, large: true),
                  const SizedBox(height: 8),
                  Text(
                    'Dostava · ${widget.delivery.street}, ${widget.delivery.city}',
                  ),
                ],
              ),
            ),
            if (_error case final String message) ...[
              const SizedBox(height: 12),
              Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (!shop.canCheckout && !shop.busy) ...[
              const SizedBox(height: 12),
              const Text('Proveri stanje korpe pre potvrde.'),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: shop.busy || !shop.canCheckout ? null : _submit,
              child: Text(
                shop.busy
                    ? 'Obrada…'
                    : _method == PaymentMethod.cashOnDelivery
                    ? 'Potvrdi porudžbinu'
                    : 'Simuliraj kartično plaćanje',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardDemo extends StatefulWidget {
  const _CardDemo();

  @override
  State<_CardDemo> createState() => _CardDemoState();
}

class _CardDemoState extends State<_CardDemo> {
  bool _declined = false;

  @override
  Widget build(BuildContext context) => ShopScaffold(
    title: 'Kartično plaćanje',
    body: ShopList(
      children: [
        if (_declined) ...[
          EmptyState(
            icon: Icons.credit_card_off_outlined,
            title: 'Simulirano plaćanje je odbijeno',
            message: 'Korpa i podaci za dostavu su sačuvani.',
            actionLabel: 'Pokušaj ponovo',
            onAction: () => setState(() => _declined = false),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Izaberi pouzeće'),
          ),
        ] else ...[
          const SectionHeading('Simulacija plaćanja'),
          const SizedBox(height: 8),
          const Text('Odaberi ishod. Simulacija ne naplaćuje karticu.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Simuliraj uspeh'),
          ),
          OutlinedButton(
            onPressed: () => setState(() => _declined = true),
            child: const Text('Simuliraj odbijanje'),
          ),
        ],
      ],
    ),
  );
}

class _OrderConfirmation extends StatelessWidget {
  const _OrderConfirmation({required this.order});

  final ShopOrder order;

  @override
  Widget build(BuildContext context) => ShopScaffold(
    title: 'Potvrda porudžbine',
    body: ShopList(
      children: [
        EmptyState(
          icon: Icons.check_circle_outline_rounded,
          title: 'Porudžbina je kreirana',
          message:
              'Porudžbina #${order.id} sačuvana je lokalno u istoriji porudžbina.',
          actionLabel: 'Moje porudžbine',
          onAction: () => Navigator.of(context).pushReplacement<void, void>(
            MaterialPageRoute(builder: (_) => const OrdersScreen()),
          ),
        ),
        ShopPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(switch (order.paymentMethod) {
                PaymentMethod.cashOnDelivery => 'Pouzećem',
                PaymentMethod.stripeTest => 'Simulirano kartično plaćanje',
              }),
              const SizedBox(height: 4),
              PriceText(order.totalMinor, large: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Nazad na korpu'),
        ),
      ],
    ),
  );
}
