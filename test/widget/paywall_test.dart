import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/app/router.dart';
import 'package:versescroll/application/premium_providers.dart';
import 'package:versescroll/data/purchases/purchase_gateway.dart';
import 'package:versescroll/domain/premium.dart';
import 'package:versescroll/features/premium/paywall_screen.dart';
import 'package:versescroll/features/home/home_extras.dart';

import '../fakes/fake_purchase_gateway.dart';
import '../helpers.dart';

Future<TestApp> openSadhak(
  WidgetTester tester, {
  FakePurchaseGateway? store,
  String path = '/sadhak',
  Size size = const Size(390, 844),
  double textScale = 1,
  bool reducedMotion = false,
  Brightness brightness = Brightness.light,
}) async {
  final app = await pumpApp(
    tester,
    purchases: store,
    size: size,
    textScale: textScale,
    reducedMotion: reducedMotion,
    brightness: brightness,
  );
  unawaited(app.container.read(routerProvider).push(path));
  await settle(tester, 5);
  return app;
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await settle(tester);
  await tester.tap(f);
  await settle(tester);
}

void main() {
  testWidgets('shows the offer with store prices, yearly pre-selected', (
    tester,
  ) async {
    await openSadhak(tester);
    expect(find.byType(PaywallScreen), findsOneWidget);
    expect(find.text('Go deeper into the Gita'), findsOneWidget);
    expect(find.text('₹699.00'), findsOneWidget);
    expect(find.text('₹1,999.00'), findsOneWidget);
    expect(find.text('Just ₹58 a month'), findsOneWidget);
    // Owner, 2026-12-03: no "stays free" card on the paywall.
    expect(find.textContaining('stays free'), findsNothing);
    expect(find.textContaining('Renews every year at ₹699.00'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Yearly'))),
      isSemantics(isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Lifetime'))),
      isSemantics(isSelected: false),
    );
  });

  testWidgets('choosing lifetime changes the terms line', (tester) async {
    await openSadhak(tester);
    await tapVisible(tester, find.text('Lifetime'));
    expect(find.text('One payment of ₹1,999.00. No renewal.'), findsOneWidget);
  });

  testWidgets('buying shows the welcome and unlocks Sadhak', (tester) async {
    final store = FakePurchaseGateway(buyResult: PurchaseOutcome.purchased);
    final app = await openSadhak(tester, store: store);
    await tapVisible(tester, find.bySemanticsLabel('Continue'));
    await settle(tester, 6);
    expect(store.bought, [SadhakProducts.yearly]);
    expect(find.text('Welcome to Sadhak'), findsOneWidget);
    expect(app.container.read(isPremiumProvider), isTrue);
    await tester.tap(find.text('Begin'));
    await settle(tester);
    expect(find.byType(PaywallScreen), findsNothing);
  });

  testWidgets('cancelled purchase stays on the offer, no message', (
    tester,
  ) async {
    await openSadhak(
      tester,
      store: FakePurchaseGateway(buyResult: PurchaseOutcome.cancelled),
    );
    await tapVisible(tester, find.bySemanticsLabel('Continue'));
    expect(find.text('Go deeper into the Gita'), findsOneWidget);
    expect(find.textContaining('did not go through'), findsNothing);
  });

  testWidgets('restore with nothing to restore explains it', (tester) async {
    await openSadhak(tester, store: FakePurchaseGateway(owned: {}));
    await tapVisible(tester, find.text('Restore purchase'));
    expect(find.textContaining('No earlier Sadhak purchase'), findsOneWidget);
  });

  testWidgets('store unavailable offers to try again', (tester) async {
    final store = FakePurchaseGateway(plans: []);
    await openSadhak(tester, store: store);
    expect(find.textContaining('Plans could not be loaded'), findsOneWidget);
    store.plans = FakePurchaseGateway().plans;
    await tapVisible(tester, find.text('Try again'));
    expect(find.text('₹699.00'), findsOneWidget);
  });

  testWidgets('a locked feature opens the paywall without a reason pill', (
    tester,
  ) async {
    await openSadhak(tester, path: '/sadhak?reason=unlimitedNotes');
    expect(find.byType(PaywallScreen), findsOneWidget);
    // Owner, 2026-12-03: no reason pill on the paywall.
    expect(find.text('Unlimited notes are part of Sadhak'), findsNothing);
  });

  testWidgets('already premium shows the thank-you view', (tester) async {
    final app = await pumpApp(tester);
    await app.container
        .read(entitlementProvider.notifier)
        .setPretendPremium(true);
    unawaited(app.container.read(routerProvider).push('/sadhak'));
    await settle(tester, 5);
    expect(find.text('Sadhak is active'), findsOneWidget);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('close button returns', (tester) async {
    await openSadhak(tester);
    await tester.tap(find.bySemanticsLabel('Close'));
    await settle(tester);
    expect(find.byType(PaywallScreen), findsNothing);
  });

  for (final (name, size, scale, dark) in [
    ('360 px, text scale 2.0', const Size(360, 740), 2.0, false),
    ('390 px, dark', const Size(390, 844), 1.0, true),
  ]) {
    testWidgets('fits without overflow: $name', (tester) async {
      await openSadhak(
        tester,
        size: size,
        textScale: scale,
        brightness: dark ? Brightness.dark : Brightness.light,
      );
      expect(tester.takeException(), isNull);
      // The one action stays on screen.
      final cta = tester.getRect(find.bySemanticsLabel('Continue'));
      expect(cta.bottom, lessThanOrEqualTo(size.height));
      expect(cta.height, greaterThanOrEqualTo(48));
    });
  }

  testWidgets('reduced motion renders the offer immediately', (tester) async {
    final app = await pumpApp(tester, reducedMotion: true);
    unawaited(app.container.read(routerProvider).push('/sadhak'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final title = find.text('Go deeper into the Gita');
    expect(title, findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: title, matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, 1);
    // No ambient ticker keeps running.
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('Profile shows the plan banners and opens the paywall', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Profile, tab')));
    await settle(tester);
    final banner = find.byKey(PlanBanners.sadhakKey);
    expect(banner, findsOneWidget);
    await tester.tap(banner);
    await settle(tester, 5);
    expect(find.byType(PaywallScreen), findsOneWidget);
  });

  testWidgets('the Shravan paywall sells the audio package', (tester) async {
    final app = await pumpApp(tester);
    unawaited(
      app.container.read(routerProvider).push('/shravan?reason=narration'),
    );
    await settle(tester, 5);
    expect(find.text('Hear the Gita'), findsOneWidget);
    expect(find.byType(PaywallScreen), findsOneWidget);
    // Owner, 2026-12-03: no reason pill on the paywall.
    expect(find.text('Chapter narrations are part of Shravan'), findsNothing);
  });

  testWidgets('Shravan sells monthly and yearly, yearly pre-selected', (
    tester,
  ) async {
    final store = FakePurchaseGateway(plans: shravanPlans);
    await openSadhak(tester, store: store, path: '/shravan');
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Lifetime'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Yearly'))),
      isSemantics(isSelected: true),
    );
    expect(
      find.textContaining('Renews every year at ₹1,999.00'),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Monthly'));
    expect(
      find.textContaining('Renews every month at ₹499.00'),
      findsOneWidget,
    );
  });
}

const shravanPlans = [
  SadhakPlan(
    id: ShravanProducts.yearly,
    kind: PlanKind.yearly,
    price: '₹1,999.00',
    rawPrice: 1999,
    currencySymbol: '₹',
  ),
  SadhakPlan(
    id: ShravanProducts.monthly,
    kind: PlanKind.monthly,
    price: '₹499.00',
    rawPrice: 499,
    currencySymbol: '₹',
  ),
];
