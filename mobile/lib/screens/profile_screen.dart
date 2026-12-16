import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shop_navigation.dart';
import '../models/shop_models.dart';
import '../providers/shop_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/shop_widgets.dart';
import 'admin_screen.dart';
import 'auth_screen.dart';
import 'catalog_screens.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(
    BuildContext context,
    ShopProvider shop,
    AppUser user,
  ) async {
    await showDialog<bool>(
      context: context,
      builder: (_) => ShopEditor(
        title: 'Uredi profil',
        labels: const ['Prikazno ime'],
        initial: [user.displayName],
        validators: [
          (value) {
            final length = (value ?? '').trim().length;
            return length < 2 || length > 40
                ? 'Unesi ime od 2 do 40 znakova.'
                : null;
          },
        ],
        numeric: false,
        save: (values) async => await shop.updateDisplayName(values.single)
            ? null
            : (shop.actionError ?? 'Profil nije sačuvan.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = shop.user;
    return ShopList(
      key: const PageStorageKey('profile'),
      children: [
        const SectionHeading('Tvoj profil'),
        const SizedBox(height: 12),
        ShopPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    shop.isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.person_outline_rounded,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      user?.displayName ?? 'Gost',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                user?.email ?? 'Prijavi se za omiljeno, korpu i porudžbine.',
              ),
              if (user != null) ...[
                const SizedBox(height: 6),
                Text(shop.isAdmin ? 'Uloga · Administrator' : 'Uloga · Kupac'),
              ],
              if (user == null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: shop.busy
                      ? null
                      : () => openShopPage<bool>(context, const AuthScreen()),
                  child: const Text('Prijava'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: shop.busy
                      ? null
                      : () => openShopPage<bool>(
                          context,
                          const AuthScreen(register: true),
                        ),
                  child: const Text('Registracija'),
                ),
              ],
            ],
          ),
        ),
        if (shop.accountError case final String error)
          ShopError(message: error, retry: shop.retryAccount),
        const SizedBox(height: 12),
        if (shop.isCustomer && user != null) ...[
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Uredi profil'),
            onTap: shop.busy ? null : () => _editProfile(context, shop, user),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Moje porudžbine'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => openShopPage<void>(context, const OrdersScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border_rounded),
            title: const Text('Omiljeno'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => openShopPage<void>(context, const FavoritesScreen()),
          ),
        ],
        if (shop.isAdmin)
          ListTile(
            leading: const Icon(Icons.store_mall_directory_outlined),
            title: const Text('Administracija'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => openShopPage<void>(context, const AdminScreen()),
          ),
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode_outlined),
          title: const Text('Tamna tema'),
          value: theme.isDark,
          onChanged: theme.setDark,
        ),
        if (user != null)
          ListTile(
            leading: const Icon(Icons.logout_rounded),
            title: const Text('Odjavi se'),
            onTap: shop.busy
                ? null
                : () async {
                    final success = await shop.signOut();
                    if (!success &&
                        context.mounted &&
                        shop.actionError != null) {
                      showShopMessage(context, shop.actionError!);
                    }
                  },
          ),
      ],
    );
  }
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopScaffold(
      title: 'Moje porudžbine',
      body: ShopList(
        children: [
          if (!shop.isCustomer)
            const EmptyState(
              icon: Icons.lock_outline,
              title: 'Potrebna je prijava kupca',
              message: 'Ovde možeš da vidiš porudžbine sa svog naloga.',
            )
          else if (shop.accountError case final String error)
            ShopError(message: error, retry: shop.retryAccount)
          else if (shop.orders.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Još nema porudžbina',
              message: 'Potvrđene porudžbine pojaviće se ovde.',
            )
          else
            for (final order in shop.orders)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OrderCard(order: order),
              ),
        ],
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, this.customer, this.action});

  final ShopOrder order;
  final String? customer;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ShopPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Porudžbina #${order.id}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            OrderStatusBadge(order.status),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          customer == null
              ? dateLabel(order.createdAt)
              : '${dateLabel(order.createdAt)} · $customer',
        ),
        const SizedBox(height: 10),
        for (final item in order.items)
          Text(
            '${item.productName} × ${item.quantity} · ${priceLabel(item.unitPriceMinor, currency: order.currency)}',
          ),
        const SizedBox(height: 10),
        PriceText(order.totalMinor, currency: order.currency),
        if (action case final Widget widget) ...[
          const SizedBox(height: 8),
          widget,
        ],
      ],
    ),
  );
}
