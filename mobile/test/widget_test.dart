import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:respawn/app.dart';
import 'package:respawn/providers/shop_provider.dart';
import 'package:respawn/screens/admin_screen.dart';
import 'package:respawn/widgets/shop_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> launch(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(RespawnApp(preferences: preferences));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    final list = find.byType(ListView).first;
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first,
    );
  } else {
    await tester.ensureVisible(finder);
  }
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.widgetWithText(FilledButton, label);
Future<void> back(WidgetTester tester) => tap(tester, find.byType(BackButton));
Finder navTab(String label) =>
    find.widgetWithText(NavigationDestination, label);
Finder field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> signIn(WidgetTester tester, String role) async {
  await tap(tester, find.widgetWithText(ActionChip, role));
  await tap(tester, button('Prijavi se'));
}

void main() {
  testWidgets('guest can sign in directly from home', (tester) async {
    await launch(tester);
    final login = button('Prijava');
    expect(login.hitTestable(), findsOneWidget);
    expect(find.text('DEMO'), findsNothing);

    await tap(tester, login);
    expect(find.text('Izaberi nalog'), findsOneWidget);
    expect(find.text('DEMO'), findsNothing);
    await signIn(tester, 'Kupac');
    expect(login, findsNothing);

    await tap(tester, navTab('Profil'));
    expect(find.text('kupac@example.test'), findsOneWidget);
    await tap(tester, find.text('Odjavi se'));
    await tap(tester, navTab('Početna'));
    expect(login.hitTestable(), findsOneWidget);
  });

  testWidgets(
    'guest can browse categories, filter, sort and recover from no results',
    (tester) async {
      await launch(tester);
      await tap(tester, find.widgetWithText(ActionChip, 'Slušalice'));
      expect(find.text('Rezultati (2)'), findsOneWidget);
      await tap(tester, find.widgetWithText(FilterChip, 'Na stanju'));
      expect(find.text('Rezultati (1)'), findsOneWidget);
      expect(find.text('Echo Pro'), findsOneWidget);
      await tap(tester, find.byTooltip('Filtriraj po brendu'));
      await tap(tester, find.text('Echo').last);
      await tester.enterText(field('Cena do (RSD)'), '10000');
      await tester.pumpAndSettle();
      expect(find.text('Nema pronađenih proizvoda'), findsOneWidget);
      await tester.enterText(field('Cena do (RSD)'), '10990');
      await tester.pumpAndSettle();
      expect(find.text('Rezultati (1)'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-query')),
        'slušalice pro',
      );
      await tester.pumpAndSettle();
      expect(find.text('Rezultati (1)'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-query')),
        'nepostojeći',
      );
      await tester.pumpAndSettle();
      await tap(tester, button('Poništi filtere'));
      expect(find.text('Rezultati (8)'), findsOneWidget);
      await tap(tester, find.byTooltip('Sortiraj'));
      await tap(tester, find.text('Najniža cena').last);
      expect(
        tester.getTopLeft(find.text('Glide M')).dy,
        lessThan(tester.getTopLeft(find.text('Pulse X1')).dy),
      );
      await tap(tester, navTab('Korpa'));
      expect(find.text('Prijavi se za korpu'), findsOneWidget);
      await tap(tester, navTab('Profil'));
      expect(find.text('Gost'), findsOneWidget);
      expect(find.text('Administracija'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'guest signs in from details and completes both payment outcomes',
    (tester) async {
      await launch(tester);
      await tap(tester, find.byKey(const ValueKey('product-nova-tkl')));
      await tap(tester, find.byTooltip('Povećaj količinu'));
      await tap(tester, button('Dodaj u korpu'));
      await tap(tester, button('Prijavi se'));
      expect(find.text('Izaberi nalog ili unesi adresu.'), findsOneWidget);
      await signIn(tester, 'Kupac');
      expect(find.text('Proizvod je dodat u korpu.'), findsOneWidget);
      await tap(
        tester,
        find.widgetWithText(OutlinedButton, 'Dodaj u omiljeno'),
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Ukloni iz omiljenog'),
        findsOneWidget,
      );
      await back(tester);
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Omiljeni proizvodi'));
      expect(find.byKey(const ValueKey('product-nova-tkl')), findsOneWidget);
      await back(tester);
      await tester.pumpAndSettle();

      await tap(tester, navTab('Korpa'));
      expect(find.text('25.980 RSD'), findsNWidgets(2));
      await tap(tester, find.byTooltip('Smanji količinu'));
      await tap(tester, button('Nastavi na dostavu'));
      await tap(tester, button('Nastavi na plaćanje'));
      expect(find.text('Unesi pet cifara.'), findsOneWidget);
      await tap(
        tester,
        find.widgetWithText(TextButton, 'Popuni primerom adrese'),
      );
      await tap(tester, button('Nastavi na plaćanje'));
      await tap(tester, find.text('Karticom · Stripe'));
      await tap(tester, button('Simuliraj kartično plaćanje'));
      await tap(
        tester,
        find.widgetWithText(OutlinedButton, 'Simuliraj odbijanje'),
      );
      expect(find.text('Simulirano plaćanje je odbijeno'), findsOneWidget);
      await tap(tester, find.widgetWithText(TextButton, 'Izaberi pouzeće'));
      await back(tester);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field('Grad')).controller?.text,
        'Novi Sad',
      );
      await tap(tester, button('Nastavi na plaćanje'));
      await tap(tester, find.text('Karticom · Stripe'));
      await tap(tester, button('Simuliraj kartično plaćanje'));
      await tap(tester, button('Simuliraj uspeh'));
      expect(find.text('Porudžbina je kreirana'), findsOneWidget);
      expect(find.text('Simulirano kartično plaćanje'), findsOneWidget);
      await tap(tester, button('Moje porudžbine'));
      expect(find.text('Porudžbina #R-002'), findsOneWidget);
      await back(tester);
      await tester.pumpAndSettle();
      expect(find.text('Korpa je prazna'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'customer account is isolated and admin can change catalog and order status',
    (tester) async {
      await launch(tester);
      await tap(tester, navTab('Profil'));
      await tap(tester, find.widgetWithText(TextButton, 'Registracija'));
      await tester.enterText(field('Prikazno ime'), 'Igrač 2');
      await tester.enterText(field('Imejl adresa'), 'igrac@domain.com');
      await tap(tester, button('Kreiraj nalog'));
      expect(
        find.text('Koristi adresu na domenu example.test.'),
        findsOneWidget,
      );
      await tester.enterText(field('Imejl adresa'), 'igrac@example.test');
      await tap(tester, button('Kreiraj nalog'));
      await tap(tester, find.text('Uredi profil'));
      await tester.enterText(field('Prikazno ime'), 'Novi nadimak');
      await tap(tester, button('Sačuvaj'));
      expect(find.text('Novi nadimak'), findsOneWidget);
      await tap(tester, find.text('Moje porudžbine'));
      expect(find.text('Još nema porudžbina'), findsOneWidget);
      final context = tester.element(find.byType(ShopScaffold));
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const AdminScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Pristup je ograničen'), findsOneWidget);
      await back(tester);
      await tester.pumpAndSettle();
      await back(tester);
      await tester.pumpAndSettle();
      await tap(tester, find.text('Odjavi se'));
      await tap(tester, button('Prijava'));
      await signIn(tester, 'Administrator');
      await tap(tester, find.text('Administracija'));

      await tap(tester, find.byTooltip('Uredi Nova TKL'));
      await tester.enterText(field('Cena (RSD)'), '11990,50');
      await tester.enterText(field('Na stanju'), '2');
      await tap(tester, button('Sačuvaj'));
      expect(find.text('11.990,50 RSD · Na stanju: 2'), findsOneWidget);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Kategorije'));
      await tap(tester, find.byTooltip('Preimenuj Tastature'));
      await tester.enterText(field('Naziv kategorije'), 'Mehaničke tastature');
      await tap(tester, button('Sačuvaj'));
      expect(find.text('Mehaničke tastature'), findsOneWidget);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Korisnici'));
      expect(find.text('Novi nadimak'), findsOneWidget);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Administratori'));
      expect(find.text('igrac@example.test'), findsNothing);
      expect(find.text('admin@example.test'), findsOneWidget);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Porudžbine'));
      await tap(tester, find.widgetWithText(OutlinedButton, 'Promeni status'));
      await tap(tester, find.text('Poslata'));
      expect(find.text('Poslata'), findsOneWidget);
      expect(context.mounted, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('small display supports large text and remembers the theme', (
    tester,
  ) async {
    await launch(tester, size: const Size(320, 640), textScale: 1.7);
    expect(button('Prijava').hitTestable(), findsOneWidget);
    await tap(tester, find.byIcon(Icons.person_outline_rounded).first);
    await tap(tester, find.byType(Switch));
    expect((await SharedPreferences.getInstance()).getBool('darkTheme'), false);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      RespawnApp(preferences: await SharedPreferences.getInstance()),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).brightness, Brightness.light);
    expect(context.read<ShopProvider>().products, hasLength(8));
    expect(tester.takeException(), isNull);
  });
}
