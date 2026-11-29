import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/domain/premium.dart';
import 'package:versescroll/domain/shravan.dart';

void main() {
  group('canUse', () {
    test('premium can use everything', () {
      for (final f in PremiumFeature.values) {
        expect(
          canUse(f, Entitlement.premium, verseId: 'bg-01-001', notesCount: 99),
          isTrue,
        );
      }
    });

    test('free trainer: only the free verses', () {
      for (final id in FreeLimits.trainerVerses) {
        expect(
          canUse(PremiumFeature.trainerAnyVerse, Entitlement.free, verseId: id),
          isTrue,
        );
        expect(
          canUse(PremiumFeature.trainerReviews, Entitlement.free, verseId: id),
          isTrue,
        );
      }
      expect(
        canUse(
          PremiumFeature.trainerAnyVerse,
          Entitlement.free,
          verseId: 'bg-01-001',
        ),
        isFalse,
      );
      expect(canUse(PremiumFeature.trainerAnyVerse, Entitlement.free), isFalse);
    });

    test('free notes stop at the limit', () {
      expect(
        canUse(
          PremiumFeature.unlimitedNotes,
          Entitlement.free,
          notesCount: FreeLimits.maxNotes - 1,
        ),
        isTrue,
      );
      expect(
        canUse(
          PremiumFeature.unlimitedNotes,
          Entitlement.free,
          notesCount: FreeLimits.maxNotes,
        ),
        isFalse,
      );
    });

    test('journal and export are paid', () {
      expect(canUse(PremiumFeature.journal, Entitlement.free), isFalse);
      expect(canUse(PremiumFeature.notebookExport, Entitlement.free), isFalse);
    });

    test('every feature has a reason line', () {
      for (final f in PremiumFeature.values) {
        expect(f.reason, contains('Sadhak'));
      }
    });
  });

  group('resolveEntitlement', () {
    test('Pretend premium only counts in debug builds', () {
      expect(
        resolveEntitlement(
          cached: Entitlement.free,
          pretendPremium: true,
          debugBuild: false,
        ),
        Entitlement.free,
      );
      expect(
        resolveEntitlement(
          cached: Entitlement.free,
          pretendPremium: true,
          debugBuild: true,
        ),
        Entitlement.premium,
      );
      expect(
        resolveEntitlement(
          cached: Entitlement.premium,
          pretendPremium: false,
          debugBuild: false,
        ),
        Entitlement.premium,
      );
    });
  });

  group('SadhakPlan', () {
    SadhakPlan plan(PlanKind k, double raw, {String sym = '₹'}) => SadhakPlan(
      id: k == PlanKind.yearly
          ? SadhakProducts.yearly
          : SadhakProducts.lifetime,
      kind: k,
      price: 'x',
      rawPrice: raw,
      currencySymbol: sym,
    );

    test('per-month from the store numbers', () {
      expect(plan(PlanKind.yearly, 699).perMonth, '₹58');
      expect(plan(PlanKind.yearly, 59.99, sym: r'$').perMonth, r'$5.00');
      expect(plan(PlanKind.lifetime, 1999).perMonth, isNull);
      expect(plan(PlanKind.yearly, 0).perMonth, isNull);
      expect(plan(PlanKind.yearly, 699, sym: '').perMonth, isNull);
    });

    test('yearly is shown first', () {
      final ordered = orderPlans([
        plan(PlanKind.lifetime, 1999),
        plan(PlanKind.yearly, 699),
      ]);
      expect(ordered.map((p) => p.kind), [PlanKind.yearly, PlanKind.lifetime]);
    });
  });

  test('old lifetime ids are still recognised', () {
    expect(SadhakProducts.all, {
      'sadhak_monthly',
      'sadhak_yearly',
      'sadhak_lifetime',
      'sadhak_lifetime_ios',
    });
    expect(packageOf(SadhakProducts.lifetime), Package.sadhak);
    expect(packageOf(SadhakProducts.lifetimeAppStore), Package.sadhak);
  });

  test('both stores offer only monthly and yearly, never lifetime', () {
    for (final appStore in [true, false]) {
      expect(SadhakProducts.forStore(appStore: appStore), {
        'sadhak_monthly',
        'sadhak_yearly',
      });
    }
  });

  test('plans show yearly, then monthly', () {
    SadhakPlan p(String id) => SadhakPlan(
      id: id,
      kind: planKindOf(id),
      price: 'x',
      rawPrice: 1,
      currencySymbol: '₹',
    );
    final ordered = orderPlans([
      p(SadhakProducts.monthly),
      p(SadhakProducts.yearly),
    ]);
    expect(ordered.map((e) => e.kind), [PlanKind.yearly, PlanKind.monthly]);
  });

  group('packages', () {
    test('products belong to one package each', () {
      expect(packageOf(SadhakProducts.yearly), Package.sadhak);
      expect(packageOf(ShravanProducts.lifetimeAppStore), Package.shravan);
      expect(packageOf(ShravanProducts.monthly), Package.shravan);
      expect(packageOf('other'), isNull);
      for (final appStore in [true, false]) {
        expect(ShravanProducts.forStore(appStore: appStore), {
          ShravanProducts.monthly,
          ShravanProducts.yearly,
        });
      }
      expect(planKindOf(SadhakProducts.lifetimeAppStore), PlanKind.lifetime);
      expect(planKindOf(ShravanProducts.monthly), PlanKind.monthly);
      expect(planKindOf(ShravanProducts.yearly), PlanKind.yearly);
    });

    test('chapter 1 is free to hear; the rest of Listen needs Shravan', () {
      for (final f in ListenFeature.values) {
        expect(canListen(f, Entitlement.free, chapter: 1), isTrue);
        for (final ch in [2, 9, 18]) {
          expect(canListen(f, Entitlement.free, chapter: ch), isFalse);
          expect(canListen(f, Entitlement.premium, chapter: ch), isTrue);
        }
        expect(f.reason, contains('Shravan'));
      }
      expect(hasFullListen(Entitlement.free), isFalse);
      expect(hasFullListen(Entitlement.premium), isTrue);
    });
  });
}
