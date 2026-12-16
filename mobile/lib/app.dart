import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme.dart';
import 'providers/shop_provider.dart';
import 'providers/theme_provider.dart';
import 'repositories/demo_shop.dart';
import 'repositories/shop_repositories.dart';
import 'screens/root_screen.dart';

class RespawnApp extends StatelessWidget {
  const RespawnApp({super.key, required this.preferences, this.repositories});
  final SharedPreferences preferences;
  final ShopRepositories? repositories;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider(preferences)),
      ChangeNotifierProvider(
        create: (_) =>
            ShopProvider(repositories ?? DemoShop().repositories)..initialize(),
      ),
    ],
    child: Consumer<ThemeProvider>(
      builder: (context, theme, child) => MaterialApp(
        title: 'Respawn',
        debugShowCheckedModeBanner: false,
        theme: RespawnTheme.light,
        darkTheme: RespawnTheme.dark,
        themeMode: theme.mode,
        locale: const Locale.fromSubtags(
          languageCode: 'sr',
          scriptCode: 'Latn',
        ),
        supportedLocales: const [
          Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const RootScreen(),
      ),
    ),
  );
}
