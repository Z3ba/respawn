import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/shop_provider.dart';
import '../screens/auth_screen.dart';

Future<T?> openShopPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

Future<bool> requireCustomer(BuildContext context) async {
  final shop = context.read<ShopProvider>();
  if (shop.isAdmin) {
    showShopMessage(context, 'Za ovu radnju koristi nalog kupca.');
    return false;
  }
  if (!shop.isCustomer) await openShopPage<bool>(context, const AuthScreen());
  return context.mounted && shop.isCustomer;
}

void showShopMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
