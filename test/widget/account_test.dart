import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/app/router.dart';
import 'package:versescroll/application/auth_providers.dart';
import 'package:versescroll/application/core_providers.dart';
import 'package:versescroll/data/settings/settings_repository.dart';
import 'package:versescroll/domain/auth.dart';
import 'package:versescroll/features/account/account_screen.dart';
import 'package:versescroll/features/account/brand_logos.dart';
import 'package:versescroll/features/account/sign_in_buttons.dart';
import 'package:versescroll/features/account/sign_up_screen.dart';
import 'package:versescroll/features/home/home_screen.dart';

import '../fakes/fake_auth_gateway.dart';

import '../helpers.dart';

const _newInstall = {
  SettingsRepository.kFirstLaunch: true,
  SettingsRepository.kAccountStepPending: true,
};

void main() {
  testWidgets('a new install is asked to sign in', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      prefs: _newInstall,
      auth: FakeAuthGateway(),
    );
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Keep your journey safe'), findsOneWidget);
    expect(find.byKey(SignInButtons.googleKey), findsOneWidget);
    // Apple shows on iOS only.
    expect(find.byKey(SignInButtons.appleKey), findsNothing);
    // Owner decision (2026-12-09): "Not now" is allowed.
    expect(find.byKey(SignUpScreen.notNowKey), findsOneWidget);
    expect(app.container.read(settingsProvider).accountStepPending, isTrue);
  });

  testWidgets('Not now goes Home without an account', (tester) async {
    final auth = FakeAuthGateway();
    final app = await pumpApp(tester, prefs: _newInstall, auth: auth);
    await tester.ensureVisible(find.byKey(SignUpScreen.notNowKey));
    await tester.tap(find.byKey(SignUpScreen.notNowKey));
    await settle(tester);
    expect(auth.signIns, isEmpty);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(app.container.read(currentUserProvider), isNull);
    expect(app.container.read(settingsProvider).accountStepPending, isFalse);
  });

  testWidgets('Apple and Google show their logos', (tester) async {
    await pumpApp(
      tester,
      prefs: _newInstall,
      auth: FakeAuthGateway(
        methods: const [SignInMethod.apple, SignInMethod.google],
      ),
    );
    expect(find.byType(AppleLogo), findsOneWidget);
    expect(find.byType(GoogleLogo), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('signing in with Google goes Home signed in', (tester) async {
    final auth = FakeAuthGateway();
    final app = await pumpApp(tester, prefs: _newInstall, auth: auth);
    await tester.tap(find.byKey(SignInButtons.googleKey));
    await settle(tester);
    expect(auth.signIns, [SignInMethod.google]);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(app.container.read(currentUserProvider)?.name, 'Test Reader');
  });

  testWidgets('cancelling stays quietly; a failure shows one line', (
    tester,
  ) async {
    final auth = FakeAuthGateway()..signInResult = null;
    await pumpApp(tester, prefs: _newInstall, auth: auth);
    await tester.tap(find.byKey(SignInButtons.googleKey));
    await settle(tester);
    expect(find.byType(SignUpScreen), findsOneWidget);

    auth.failure = const AuthFailure('Could not reach the sign-in service.');
    await tester.tap(find.byKey(SignInButtons.googleKey));
    await settle(tester);
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Could not reach the sign-in service.'), findsOneWidget);
  });

  testWidgets('no sign-up page without accounts, or when updating', (
    tester,
  ) async {
    // Build without Supabase keys.
    await pumpApp(tester, prefs: _newInstall);
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('existing users are not interrupted', (tester) async {
    await pumpApp(tester, auth: FakeAuthGateway());
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('sign-up survives text scale 2.0', (tester) async {
    await pumpApp(
      tester,
      prefs: _newInstall,
      auth: FakeAuthGateway(),
      textScale: 2,
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  testWidgets('Profile shows Sign out and Delete account when signed in', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      auth: FakeAuthGateway(
        user: const AppUser(
          id: 'u1',
          email: 'reader@example.com',
          name: 'Test Reader',
          method: SignInMethod.google,
        ),
      ),
    );
    app.container.read(routerProvider).go('/profile');
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Delete account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
  });

  testWidgets('Test sign-up again restarts first launch, signed out', (
    tester,
  ) async {
    final auth = FakeAuthGateway(
      user: const AppUser(
        id: 'u1',
        email: 'reader@example.com',
        name: 'Test Reader',
        method: SignInMethod.google,
      ),
    );
    final app = await pumpApp(tester, auth: auth);
    app.container.read(routerProvider).go('/profile');
    await settle(tester);
    final row = find.text('Test sign-up again (debug)');
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await settle(tester);
    expect(auth.signOuts, 1);
    expect(app.container.read(settingsProvider).firstLaunchDone, isFalse);
    expect(find.text('Begin'), findsOneWidget);
  });

  testWidgets('Account: sign out and delete', (tester) async {
    final auth = FakeAuthGateway(
      user: const AppUser(
        id: 'u1',
        email: 'reader@example.com',
        name: 'Test Reader',
        method: SignInMethod.google,
      ),
    );
    final app = await pumpApp(tester, auth: auth);
    app.container.read(routerProvider).go('/profile/account');
    await settle(tester);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('Test Reader'), findsOneWidget);
    expect(find.textContaining('Signed in with Google'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await settle(tester);
    expect(auth.signOuts, 1);
    expect(find.byKey(SignInButtons.googleKey), findsOneWidget);

    // Sign in again from here, then delete.
    await tester.tap(find.byKey(SignInButtons.googleKey));
    await settle(tester);
    await tester.tap(find.text('Delete account'));
    await settle(tester);
    expect(
      find.textContaining('does not cancel a subscription'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    expect(auth.deletes, 1);
    expect(app.container.read(currentUserProvider), isNull);
  });

  testWidgets('Profile shows the Account row only with accounts', (
    tester,
  ) async {
    final app = await pumpApp(tester, auth: FakeAuthGateway());
    app.container.read(routerProvider).go('/profile');
    await settle(tester);
    // Signed out: a Sign in row.
    // The page scroll, not the plan banners' sideways one.
    await tester.scrollUntilVisible(
      find.text('Sign in'),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.text('With Apple or Google'), findsOneWidget);
  });
}
