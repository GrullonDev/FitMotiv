import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/network/api_exception.dart';
import 'package:fit_motiv/features/auth/domain/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fakes.dart';

void main() {
  testWidgets('no stored session: app starts on the login screen', (
    tester,
  ) async {
    final app = TestApp();
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(app.auth.validateCalls, 1);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byKey(const Key('login_submit')), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('valid session: app opens the dashboard with live data', (
    tester,
  ) async {
    final app = TestApp(
      auth: FakeAuthRepository(
        session: const SessionCheck(
          SessionStatus.authenticated,
          profile: testUser,
        ),
      ),
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('Hello, Ana!'), findsOneWidget);
    expect(find.text('3 of 8 glasses'), findsOneWidget);
    expect(find.text('Morning Cardio'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    // Today's quote sits above the workout card.
    expect(find.text('Stay strong'), findsOneWidget);

    // The quote card pushes hydration down: bring the button into view.
    await tester.ensureVisible(find.byKey(const Key('water_add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('water_add')));
    await tester.pumpAndSettle();
    expect(find.text('4 of 8 glasses'), findsOneWidget);
    expect(app.water.glasses, 4);

    // The progress snapshot sits below the hydration card on Home.
    await tester.scrollUntilVisible(find.text('160.5 lbs'), 200);
    expect(find.text('160.5 lbs'), findsOneWidget);
  });

  testWidgets('unreachable API keeps tokens and offers retry', (tester) async {
    final app = TestApp(
      auth: FakeAuthRepository(
        session: const SessionCheck(
          SessionStatus.unreachable,
          error: ApiException(ApiErrorKind.network),
        ),
      ),
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text("We couldn't verify your session."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(app.auth.logoutCalls, 0);

    app.auth.session = const SessionCheck(
      SessionStatus.authenticated,
      profile: testUser,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Ana!'), findsOneWidget);
  });

  testWidgets('login failure is shown to the user', (tester) async {
    final app = TestApp();
    app.auth.loginError = const ApiException(
      ApiErrorKind.unauthorized,
      statusCode: 401,
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'ana@example.com',
    );
    await tester.enterText(find.byKey(const Key('login_password')), 'x');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);

    app.auth.loginError = null;
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Ana!'), findsOneWidget);
  });

  testWidgets('dashboard error is surfaced, not hidden as empty data', (
    tester,
  ) async {
    final app = TestApp(
      auth: FakeAuthRepository(
        session: const SessionCheck(
          SessionStatus.authenticated,
          profile: testUser,
        ),
      ),
    );
    app.water.error = const ApiException(ApiErrorKind.server, statusCode: 500);
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.text('The server had a problem. Please try again later.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('water_count')), findsNothing);
  });

  testWidgets('session expiry from the network layer returns to login', (
    tester,
  ) async {
    final app = TestApp(
      auth: FakeAuthRepository(
        session: const SessionCheck(
          SessionStatus.authenticated,
          profile: testUser,
        ),
      ),
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    expect(find.text('Hello, Ana!'), findsOneWidget);

    app.sessionExpiry.notifyExpired();
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(
      find.text('Your session has expired. Please sign in again.'),
      findsOneWidget,
    );
  });

  testWidgets('logout clears the session and shows login', (tester) async {
    final app = TestApp(
      auth: FakeAuthRepository(
        session: const SessionCheck(
          SessionStatus.authenticated,
          profile: testUser,
        ),
      ),
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('ana@example.com'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('logout_button')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout_confirm')));
    await tester.pumpAndSettle();

    expect(app.auth.logoutCalls, 1);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Spanish locale renders Spanish strings', (tester) async {
    final app = TestApp(locale: const Locale('es'));
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(find.text('Iniciar Sesión'), findsOneWidget);
  });

  testWidgets('release build without API_URL shows a configuration error', (
    tester,
  ) async {
    final app = TestApp(
      config: AppConfig.resolve(
        apiUrlDefine: '',
        appEnvDefine: '',
        httpLogDefine: false,
        platform: TargetPlatform.iOS,
        isRelease: true,
      ),
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.text('The app is not configured: API_URL is missing in this build.'),
      findsOneWidget,
    );
    expect(app.auth.validateCalls, 0);
  });
}
