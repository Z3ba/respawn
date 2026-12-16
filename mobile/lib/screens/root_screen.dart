import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shop_navigation.dart';
import '../providers/shop_provider.dart';
import 'auth_screen.dart';
import 'catalog_screens.dart';
import 'checkout_screens.dart';
import 'profile_screen.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _tab = 0;
  String? _category;
  int _browseRevision = 0;

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index);
  }

  void _browse(String? category) {
    setState(() {
      _category = category;
      _browseRevision++;
      _tab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = context.select((ShopProvider shop) => shop.cartCount);
    final (isGuest, busy) = context.select(
      (ShopProvider shop) => (shop.user == null, shop.busy),
    );
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'respawn.',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -1.2,
          ),
        ),
        actions: [
          if (_tab == 0 && isGuest)
            FilledButton(
              onPressed: busy
                  ? null
                  : () => openShopPage<bool>(context, const AuthScreen()),
              child: const Text('Prijava'),
            ),
          IconButton(
            tooltip: 'Omiljeni proizvodi',
            onPressed: () async {
              if (await requireCustomer(context) && context.mounted) {
                await openShopPage<void>(context, const FavoritesScreen());
              }
            },
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            HomeScreen(onBrowse: _browse),
            SearchScreen(
              category: _category,
              browseRevision: _browseRevision,
              onCategoryChanged: (category) =>
                  setState(() => _category = category),
            ),
            CartScreen(onBrowse: () => _browse(null)),
            const ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        labelBehavior: largeText
            ? NavigationDestinationLabelBehavior.alwaysHide
            : null,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Početna',
          ),
          const NavigationDestination(
            icon: Icon(Icons.search_rounded),
            label: 'Pretraga',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: count,
              isLabelVisible: count > 0,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge.count(
              count: count,
              isLabelVisible: count > 0,
              child: const Icon(Icons.shopping_bag_rounded),
            ),
            label: 'Korpa',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
