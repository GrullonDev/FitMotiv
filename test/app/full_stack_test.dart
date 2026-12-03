// Full-stack tests: real AuthRepositoryImpl + ApiClient + AuthInterceptor +
// datasources inside the real FitMotivApp; only the HTTP adapter is faked.
// Adapted from QA-B's B-v1 suite (scenario ids QA1..QA16 kept).
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fit_motiv/core/app/app.dart';
import 'package:fit_motiv/core/config/app_config.dart';
import 'package:fit_motiv/core/l10n/app_language.dart';
import 'package:fit_motiv/core/network/accept_language_interceptor.dart';
import 'package:fit_motiv/core/network/api_client.dart';
import 'package:fit_motiv/core/network/auth_interceptor.dart';
import 'package:fit_motiv/core/network/dio_factory.dart';
import 'package:fit_motiv/core/session/session_expiry_notifier.dart';
import 'package:fit_motiv/core/storage/token_storage.dart';
import 'package:fit_motiv/features/auth/data/auth_api_datasource.dart';
import 'package:fit_motiv/features/auth/data/auth_repository_impl.dart';
import 'package:fit_motiv/features/dashboard/data/quote_repository.dart';
import 'package:fit_motiv/features/hydration/data/water_api_datasource.dart';
import 'package:fit_motiv/features/progress/data/progress_api_datasource.dart';
import 'package:fit_motiv/features/routines/data/workout_api_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_http.dart';

const expiredText = 'Your session has expired. Please sign in again.';

ResponseBody err(int status, String msg, {bool topLevelOnly = false}) =>
    jsonBody(status, {
      'success': false,
      'message': msg,
      if (!topLevelOnly) 'error': {'message': msg},
    });

ResponseBody page(List<Object> items) => jsonBody(200, {
  'success': true,
  'data': items,
  'pagination': {
    'limit': 50,
    'offset': 0,
    'count': items.length,
    'has_more': false,
  },
});

class FakeServer {
  int gen = 1;
  String get access => 'acc-SECRET-$gen';
  String get refresh => 'ref-SECRET-$gen';
  int refreshCalls = 0;
  bool refreshRejects = false;
  bool meNetworkError = false;
  int logoutCalls = 0;
  String? logoutAuth;
  Object? logoutBody;
  final revoked = <String>{};

  /// Per-path override (path suffix -> response).
  final overrides = <String, FutureOr<ResponseBody> Function(RequestOptions)>{};

  List<Object> weights = [];
  List<Object> goals = [];
  List<Object> sessions = [];
  List<Object> workouts = [];
  int glasses = 0;
  bool hasRandomWorkout = false;
  final paths = <String>[];

  /// `Accept-Language` of each request, in order (null when absent).
  final languages = <String?>[];

  bool _authed(RequestOptions o) =>
      o.headers['Authorization'] == 'Bearer $access';

  Future<ResponseBody> handle(RequestOptions o) async {
    paths.add('${o.method} ${o.path}');
    languages.add(o.headers[AcceptLanguageInterceptor.header] as String?);
    for (final e in overrides.entries) {
      if (o.path.endsWith(e.key)) return e.value(o);
    }
    final p = o.path;
    if (p.endsWith('/auth/refresh')) {
      refreshCalls++;
      final given = (o.data as Map)['refresh_token'];
      if (refreshRejects || given != refresh) {
        return err(401, 'Invalid refresh token');
      }
      revoked.add(refresh);
      gen++;
      return ok({'access_token': access, 'refresh_token': refresh});
    }
    if (p.endsWith('/auth/login')) {
      final body = o.data as Map;
      if (body['password'] != 'Secret123') {
        return err(401, 'Invalid email or password');
      }
      return ok({'access_token': access, 'refresh_token': refresh});
    }
    if (p.contains('/workouts')) {
      if (p.endsWith('/random')) {
        return hasRandomWorkout
            ? ok(workouts.first)
            : err(404, 'No workouts found');
      }
      return page(workouts);
    }
    if (p.endsWith('/quotes/random')) {
      return ok({'text': 'Keep going', 'author': 'QA'});
    }
    // Everything below requires auth.
    if (p.endsWith('/users/me') && meNetworkError) {
      connectionError(o);
    }
    if (!_authed(o)) return err(401, 'Invalid or expired token');
    if (p.endsWith('/auth/logout')) {
      logoutCalls++;
      logoutAuth = o.headers['Authorization'] as String?;
      logoutBody = o.data;
      final rt = (o.data as Map)['refresh_token'];
      if (rt is String) revoked.add(rt);
      return ok({'message': 'Logged out successfully'});
    }
    if (p.endsWith('/users/me')) {
      return ok({'id': 'u1', 'email': 'qa@example.com', 'full_name': 'Qa B'});
    }
    if (p.endsWith('/progress/weight')) return page(weights);
    if (p.endsWith('/progress/goals')) return page(goals);
    if (p.endsWith('/progress/sessions')) return page(sessions);
    if (p.endsWith('/nutrition/water')) {
      if (o.method == 'PUT') glasses = (o.data as Map)['glasses'] as int;
      return ok({'glasses': glasses, 'date': '2026-11-29'});
    }
    return err(404, 'Not found');
  }
}

/// Scrolls Profile to the logout button and taps it.
Future<void> tapLogout(WidgetTester t) async {
  final button = find.byKey(const Key('logout_button'));
  await t.scrollUntilVisible(
    button,
    100,
    scrollable: find.byType(Scrollable).last,
  );
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.tap(button);
}

class Harness {
  Harness(
    this.server, {
    String? access,
    String? refresh,
    this.locale = const Locale('en'),
    this.language,
  }) : storage = InMemoryTokenStorage(
         accessToken: access,
         refreshToken: refresh,
       );

  final FakeServer server;
  final InMemoryTokenStorage storage;
  final Locale locale;

  /// App language controller; when set it also drives `Accept-Language`.
  final LocaleController? language;
  final notifier = SessionExpiryNotifier();
  int expiredNotifications = 0;

  Widget build() {
    final adapter = FakeHttpAdapter(server.handle);
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://api.test',
        contentType: Headers.jsonContentType,
      ),
    )..httpClientAdapter = adapter;
    final refreshDio = Dio(
      BaseOptions(
        baseUrl: 'http://api.test',
        contentType: Headers.jsonContentType,
      ),
    )..httpClientAdapter = adapter;
    final language = this.language;
    if (language != null) {
      dio.interceptors.add(
        AcceptLanguageInterceptor(() => language.languageTag),
      );
    }
    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: storage,
        dio: dio,
        refreshDio: refreshDio,
        onSessionExpired: notifier.notifyExpired,
      ),
    );
    notifier.addListener(() => expiredNotifications++);
    final client = ApiClient(dio);
    return FitMotivApp(
      config: const AppConfig(
        apiBaseUrl: 'http://api.test',
        environment: AppEnvironment.prod, // hide dev chip
        httpLogging: false,
      ),
      authRepository: AuthRepositoryImpl(
        datasource: AuthApiDatasource(client),
        tokenStorage: storage,
      ),
      workoutRepository: WorkoutApiDatasource(
        client,
        languageCode: () =>
            (language?.locale ??
                    LocaleController.resolve(AppLanguage.system, [locale]))
                .languageCode,
      ),
      progressRepository: ProgressApiDatasource(client),
      waterRepository: WaterApiDatasource(client),
      quoteRepository: QuoteApiRepository(client),
      sessionExpiry: notifier,
      localeController: language,
      locale: locale,
    );
  }
}

/// Asserts exactly [n] (0 or 1) session-expired snackbars over the whole
/// snackbar queue.
Future<void> expectExpiredSnackbars(WidgetTester tester, int n) async {
  await tester.pumpAndSettle();
  expect(find.text(expiredText), n == 0 ? findsNothing : findsOneWidget);
  // Drain: a queued second snackbar would appear after the first closes.
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
  expect(find.text(expiredText), findsNothing);
}

void main() {
  testWidgets('QA1 no tokens -> login, no API call to /users/me', (t) async {
    final s = FakeServer();
    final h = Harness(s);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(s.paths.where((p) => p.contains('/users/me')), isEmpty);
  });

  testWidgets('QA2 valid tokens -> /users/me -> dashboard', (t) async {
    final s = FakeServer();
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(s.paths.first, 'GET /api/v1/users/me');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Hello, Qa!'), findsOneWidget);
    expect(s.refreshCalls, 0);
  });

  testWidgets('QA3 expired access + valid refresh -> silent refresh', (
    t,
  ) async {
    final s = FakeServer();
    final h = Harness(s, access: 'acc-expired', refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(s.refreshCalls, 1);
    expect(h.storage.accessToken, s.access);
    expect(h.storage.refreshToken, s.refresh);
    expect(h.expiredNotifications, 0);
    await expectExpiredSnackbars(t, 0);
  });

  testWidgets('QA4 revoked refresh at STARTUP -> login, tokens cleared, '
      'exactly one notice', (t) async {
    final s = FakeServer()..refreshRejects = true;
    final h = Harness(s, access: 'acc-expired', refresh: 'ref-revoked');
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(await h.storage.hasTokens(), isFalse);
    expect(s.refreshCalls, 1);
    expect(h.expiredNotifications, 1);
    await expectExpiredSnackbars(t, 1);
  });

  testWidgets('QA4-es revoked refresh at startup -> one Spanish notice', (
    t,
  ) async {
    final s = FakeServer()..refreshRejects = true;
    final h = Harness(
      s,
      access: 'acc-expired',
      refresh: 'ref-revoked',
      locale: const Locale('es'),
    );
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    const esNotice = 'Tu sesión expiró. Inicia sesión de nuevo.';
    expect(find.text(esNotice), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    expect(find.text(esNotice), findsNothing);
  });

  for (final (name, failure, message) in <(String, FakeHandler, String)>[
    (
      '503',
      (_) async => err(503, 'Service unavailable'),
      'The server had a problem. Please try again later.',
    ),
    (
      '429',
      (_) async => err(429, 'Too many requests'),
      'Too many requests. Please wait a moment and try again.',
    ),
    (
      'timeout',
      (o) async => throw DioException(
        requestOptions: o,
        type: DioExceptionType.connectionTimeout,
      ),
      'The server took too long to respond. Please try again.',
    ),
  ]) {
    testWidgets('refresh failing with $name at startup keeps the session and '
        'offers retry', (t) async {
      final s = FakeServer();
      s.overrides['/auth/refresh'] = failure;
      final h = Harness(s, access: 'acc-expired', refresh: s.refresh);
      await t.pumpWidget(h.build());
      await t.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(h.storage.accessToken, 'acc-expired');
      expect(h.storage.refreshToken, s.refresh);
      expect(h.expiredNotifications, 0);
      await expectExpiredSnackbars(t, 0);

      s.overrides.remove('/auth/refresh');
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  }

  testWidgets('F1 stored access token rejected and no refresh token at '
      'startup -> login with exactly one notice', (t) async {
    final s = FakeServer();
    final h = Harness(s, access: 'acc-garbage');
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(s.refreshCalls, 0);
    await expectExpiredSnackbars(t, 1);
  });

  testWidgets('F8 user logout whose refresh is rejected shows no '
      '"session expired" notice', (t) async {
    final s = FakeServer();
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    h.storage.accessToken = 'acc-expired';
    s.refreshRejects = true;
    await t.tap(find.text('Profile'));
    await t.pumpAndSettle();
    await tapLogout(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout_confirm')));
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(await h.storage.hasTokens(), isFalse);
    await expectExpiredSnackbars(t, 0);
  });

  testWidgets('QA5 revoked refresh at RUNTIME with concurrent 401s -> one '
      'refresh, login, exactly one notice', (t) async {
    final s = FakeServer()..weights = [];
    final h = Harness(s, access: s.access, refresh: s.refresh);
    // /users/me ok at startup; then every other authed call is 401 and the
    // refresh token is rejected.
    s.overrides['/progress/weight'] = (_) => err(401, 'expired');
    s.overrides['/progress/goals'] = (_) => err(401, 'expired');
    s.overrides['/progress/sessions'] = (_) => err(401, 'expired');
    s.overrides['/nutrition/water'] = (_) => err(401, 'expired');
    s.refreshRejects = true;
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(await h.storage.hasTokens(), isFalse);
    expect(h.expiredNotifications, 1);
    expect(s.refreshCalls, 1);
    await expectExpiredSnackbars(t, 1);
  });

  testWidgets('QA6 concurrent 401s on expired access share ONE refresh and '
      'all screens load', (t) async {
    final s = FakeServer()
      ..weights = [
        {'id': 'w1', 'weight': 170.0, 'recorded_at': '2026-11-29T10:00:00Z'},
      ]
      ..glasses = 2;
    final h = Harness(s, access: s.access, refresh: s.refresh);
    final oldGen = s.gen;
    // Make the server consider gen1 access invalid but gen1 refresh valid.
    s.overrides['/progress/weight'] = (o) =>
        o.headers['Authorization'] == 'Bearer acc-SECRET-$oldGen'
        ? err(401, 'expired')
        : page(s.weights);
    s.overrides['/progress/goals'] = (o) =>
        o.headers['Authorization'] == 'Bearer acc-SECRET-$oldGen'
        ? err(401, 'expired')
        : page(s.goals);
    s.overrides['/progress/sessions'] = (o) =>
        o.headers['Authorization'] == 'Bearer acc-SECRET-$oldGen'
        ? err(401, 'expired')
        : page(s.sessions);
    s.overrides['/nutrition/water'] = (o) =>
        o.headers['Authorization'] == 'Bearer acc-SECRET-$oldGen'
        ? err(401, 'expired')
        : ok({'glasses': s.glasses});
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(s.refreshCalls, 1);
    expect(h.expiredNotifications, 0);
    expect(find.text('2 of 8 glasses'), findsOneWidget);
    // The progress snapshot sits below the hydration card on Home.
    await t.scrollUntilVisible(find.text('170.0 lbs'), 200);
    expect(find.text('170.0 lbs'), findsWidgets);
  });

  testWidgets('QA7 network error at startup keeps tokens, Retry recovers', (
    t,
  ) async {
    final s = FakeServer()..meNetworkError = true;
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text("We couldn't verify your session."), findsOneWidget);
    expect(
      find.text(
        'Could not reach the server. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(h.storage.accessToken, s.access);
    expect(h.storage.refreshToken, s.refresh);
    s.meNetworkError = false;
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('QA8 network error during startup refresh keeps tokens', (
    t,
  ) async {
    final s = FakeServer();
    s.overrides['/auth/refresh'] = connectionError;
    final h = Harness(s, access: 'acc-expired', refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(h.storage.refreshToken, s.refresh);
    expect(h.expiredNotifications, 0);
  });

  testWidgets('QA9 login -> home; logout sends Bearer + refresh token, '
      'clears tokens', (t) async {
    final s = FakeServer();
    final h = Harness(s);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).at(0), 'qa@example.com');
    await t.enterText(find.byType(TextFormField).at(1), 'wrongPass1');
    await t.tap(find.byKey(const Key('login_submit')));
    await t.pumpAndSettle();
    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.text(expiredText), findsNothing);
    await t.enterText(find.byType(TextFormField).at(1), 'Secret123');
    await t.tap(find.byKey(const Key('login_submit')));
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    final refreshAtLogout = h.storage.refreshToken;
    await t.tap(find.text('Profile'));
    await t.pumpAndSettle();
    await tapLogout(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout_confirm')));
    await t.pumpAndSettle();
    expect(s.logoutCalls, 1);
    expect(s.logoutAuth, 'Bearer ${s.access}');
    expect((s.logoutBody! as Map)['refresh_token'], refreshAtLogout);
    expect(await h.storage.hasTokens(), isFalse);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('QA10 logout with expired access refreshes, revokes NEW '
      'refresh token', (t) async {
    final s = FakeServer();
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    h.storage.accessToken = 'acc-expired';
    await t.tap(find.text('Profile'));
    await t.pumpAndSettle();
    await tapLogout(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout_confirm')));
    await t.pumpAndSettle();
    expect(s.refreshCalls, 1);
    expect(s.logoutCalls, 1);
    expect((s.logoutBody! as Map)['refresh_token'], s.refresh);
    expect(s.revoked, contains(s.refresh));
    expect(await h.storage.hasTokens(), isFalse);
  });

  testWidgets('QA11 empty states: routines, weight, goals, sessions, water, '
      'workout of the day', (t) async {
    final s = FakeServer();
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(find.text('0 of 8 glasses'), findsOneWidget);
    expect(find.text('No workout of the day yet'), findsOneWidget);
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Routines'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No routines yet'), findsOneWidget);
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Progress'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No weight records'), findsOneWidget);
    await t.tap(find.text('Goals'));
    await t.pumpAndSettle();
    expect(find.text('No goals'), findsOneWidget);
    await t.tap(find.text('Sessions'));
    await t.pumpAndSettle();
    expect(find.text('No sessions yet'), findsOneWidget);
  });

  testWidgets('QA12 server errors are surfaced, never shown as empty', (
    t,
  ) async {
    final s = FakeServer();
    for (final p in [
      '/workouts',
      '/progress/weight',
      '/progress/goals',
      '/progress/sessions',
    ]) {
      s.overrides[p] = (_) => err(500, 'Internal server error');
    }
    s.overrides['/nutrition/water'] = (o) => throw DioException(
      requestOptions: o,
      type: DioExceptionType.receiveTimeout,
    );
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    expect(
      find.text('The server took too long to respond. Please try again.'),
      findsOneWidget,
    );
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Routines'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No routines yet'), findsNothing);
    expect(
      find.text('The server had a problem. Please try again later.'),
      findsWidgets,
    );
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Progress'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No weight records'), findsNothing);
    expect(
      find.text('The server had a problem. Please try again later.'),
      findsWidgets,
    );
  });

  testWidgets('QA13 top-level-only validation message surfaced (water PUT)', (
    t,
  ) async {
    final s = FakeServer()..glasses = 100;
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    s.overrides['/nutrition/water'] = (o) => o.method == 'PUT'
        ? err(400, 'glasses must be between 0 and 100', topLevelOnly: true)
        : ok({'glasses': 100});
    await t.tap(find.byKey(const Key('water_add')));
    await t.pumpAndSettle();
    expect(find.text('glasses must be between 0 and 100'), findsOneWidget);
    expect(find.text('100 of 8 glasses'), findsOneWidget);
  });

  testWidgets('QA14 retried request 401 again -> no loop, one expiry', (
    t,
  ) async {
    final s = FakeServer();
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    var weightCalls = 0;
    s.overrides['/progress/weight'] = (_) {
      weightCalls++;
      return err(401, 'nope');
    };
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Progress'),
      ),
    );
    await t.pumpAndSettle();
    await t.drag(find.byType(RefreshIndicator).first, const Offset(0, 400));
    await t.pumpAndSettle();
    expect(weightCalls, lessThanOrEqualTo(2));
    expect(s.refreshCalls, 1);
    expect(h.expiredNotifications, 1);
    expect(find.text('Welcome back'), findsOneWidget);
    await expectExpiredSnackbars(t, 1);
  });

  testWidgets('workout with exercises from the API: detail and player', (
    t,
  ) async {
    final workout = {
      'id': '6f0c9c1e-0000-4000-8000-000000000001',
      'user_id': null,
      'name': 'Core Crusher',
      'description': 'Core work',
      'duration': 20,
      'difficulty': 'Intermediate',
      'category': 'Core',
      'equipment': ['Yoga Mat'],
      'is_public': true,
      'created_at': '2026-11-30T00:00:00Z',
    };
    final detail = {
      ...workout,
      'exercises': [
        {
          'id': 'e2',
          'name': 'Crunches',
          'description': 'Slow and controlled',
          'category': 'Core',
          'seconds': null,
          'reps': 12,
          'rest_seconds': 10,
          'sort_order': 2,
          'image_url': null,
        },
        {
          'id': 'e1',
          'name': 'Plank',
          'description': '',
          'category': 'Core',
          'seconds': 30,
          'reps': null,
          'rest_seconds': 15,
          'sort_order': 1,
          'image_url': '',
        },
      ],
    };
    final s = FakeServer()..workouts = [workout];
    s.overrides['/workouts/${workout['id']}'] = (_) => ok(detail);
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Routines'),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Core Crusher'));
    await t.pumpAndSettle();
    expect(find.text('2 exercises'), findsOneWidget);
    expect(find.text('30 s'), findsOneWidget);
    expect(find.text('12 reps'), findsOneWidget);
    // sort_order respected: Plank (1) before Crunches (2).
    expect(
      t.getTopLeft(find.text('Plank')).dy,
      lessThan(t.getTopLeft(find.text('Crunches')).dy),
    );
    await t.tap(find.byKey(const Key('start_workout')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('player_title')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('player_title'))).data, 'Plank');
    expect(find.byKey(const Key('player_timer')), findsOneWidget);
    // Leave the player cleanly (timer cancelled on dispose).
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Quit'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('start_workout')), findsOneWidget);
  });

  testWidgets('workout without exercises keeps the empty state', (t) async {
    final workout = {'id': 'w-empty', 'name': 'Empty', 'exercises': <Object>[]};
    final s = FakeServer()..workouts = [workout];
    s.overrides['/workouts/w-empty'] = (_) => ok(workout);
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Routines'),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Empty'));
    await t.pumpAndSettle();
    expect(find.text('This workout has no exercises yet.'), findsOneWidget);
    expect(find.byKey(const Key('start_workout')), findsNothing);
  });

  testWidgets('quote API down -> bundled quote is labelled as offline', (
    t,
  ) async {
    final s = FakeServer();
    s.overrides['/quotes/random'] = (_) => err(503, 'down');
    final h = Harness(s, access: s.access, refresh: s.refresh);
    await t.pumpWidget(h.build());
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('quote_fallback')), 200);
    expect(find.text('Offline quote (server unavailable)'), findsOneWidget);
  });

  test('QA15 late 401 after a rejected refresh notifies only once', () async {
    // Request A and B in flight with the same stale token; A's 401 triggers a
    // rejected refresh; B's 401 arrives after that refresh completed.
    final storage = InMemoryTokenStorage(
      accessToken: 'stale',
      refreshToken: 'revoked',
    );
    final releaseB = Completer<void>();
    final adapter = FakeHttpAdapter((o) async {
      if (o.path.endsWith('/auth/refresh')) return err(401, 'revoked');
      if (o.path.endsWith('/b')) await releaseB.future;
      return err(401, 'expired');
    });
    final dio = fakeDio(adapter);
    var notified = 0;
    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: storage,
        dio: dio,
        refreshDio: fakeDio(adapter),
        onSessionExpired: () => notified++,
      ),
    );
    final a = dio
        .get<Object?>('/a')
        .catchError((_) => Response<Object?>(requestOptions: RequestOptions()));
    final b = dio
        .get<Object?>('/b')
        .catchError((_) => Response<Object?>(requestOptions: RequestOptions()));
    await a;
    releaseB.complete();
    await b;
    final refreshes = adapter.requests
        .where((r) => r.path.endsWith('/auth/refresh'))
        .length;
    expect(refreshes, 1);
    expect(notified, 1);
  });

  test('QA16 HTTP log never prints tokens/passwords/bodies', () async {
    final s = FakeServer();
    final storage = InMemoryTokenStorage();
    final lines = <String>[];
    final original = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => lines.add(m ?? '');
    try {
      final dio = createDio(
        config: const AppConfig(
          apiBaseUrl: 'http://api.test',
          environment: AppEnvironment.dev,
          httpLogging: true,
        ),
        tokenStorage: storage,
      )..httpClientAdapter = FakeHttpAdapter(s.handle);
      final client = ApiClient(dio);
      final repo = AuthRepositoryImpl(
        datasource: AuthApiDatasource(client),
        tokenStorage: storage,
      );
      await expectLater(
        repo.login(email: 'qa@example.com', password: 'wrongPass1'),
        throwsA(anything),
      );
      await repo.login(email: 'qa@example.com', password: 'Secret123');
      await ProgressApiDatasource(client).getWeightLog();
      await repo.logout();
    } finally {
      debugPrint = original;
    }
    expect(lines, isNotEmpty);
    for (final l in lines) {
      expect(l, isNot(contains('SECRET')));
      expect(l, isNot(contains('Secret123')));
      expect(l, isNot(contains('wrongPass1')));
      expect(l, isNot(contains('Bearer')));
      expect(l, isNot(contains('qa@example.com')));
    }
  });
}
