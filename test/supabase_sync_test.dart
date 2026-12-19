import 'dart:convert';
import 'dart:io';

import 'package:digimala/core/backend/backend_environment.dart';
import 'package:digimala/core/backend/backend_session_store.dart';
import 'package:digimala/core/backend/supabase_auth_repository.dart';
import 'package:digimala/core/backend/supabase_client.dart';
import 'package:digimala/core/backend/uuid_util.dart';
import 'package:digimala/core/preferences/app_preferences.dart';
import 'package:digimala/core/sync/sync_controller.dart';
import 'package:digimala/core/sync/sync_models.dart';
import 'package:digimala/design_system/widgets/digimala_mark.dart';
import 'package:digimala/features/admin/presentation/platform_admin_screen.dart';
import 'package:digimala/features/auth/domain/auth_models.dart';
import 'package:digimala/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:digimala/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DirectHttpOverrides extends HttpOverrides {}

class _MemorySessionStore extends BackendSessionStore {
  _MemorySessionStore() : super(const FlutterSecureStorage());
  String? _access;
  String? _refresh;

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

void main() {
  test('uuid_util produces valid deterministic UUIDs for legacy ids', () {
    final a1 = deterministicUuid('session_1700000000000');
    final a2 = deterministicUuid('session_1700000000000');
    final b = deterministicUuid('session_1700000000001');

    expect(isValidUuid(a1), isTrue);
    expect(a1, equals(a2));
    expect(a1, isNot(equals(b)));
    expect(isValidUuid(newUuid()), isTrue);
  });

  test(
    'SyncController deduplicates pending operations by type and entityId',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(syncControllerProvider.notifier);
      await ctrl.enqueue(
        operationType: SyncOperationType.completedJapSession,
        entityId: 'session_1',
        payload: {'totalJap': 54},
      );
      await ctrl.enqueue(
        operationType: SyncOperationType.completedJapSession,
        entityId: 'session_1',
        payload: {'totalJap': 108},
      );

      final state = container.read(syncControllerProvider);
      expect(state.items.length, 1);
      expect(state.items.first.payload['totalJap'], 108);
    },
  );

  testWidgets('MorphingDigiMalaMark animates cleanly without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: MorphingDigiMalaMark(size: 96))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byType(MorphingDigiMalaMark), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PlatformAdminScreen stays locked for non-super-admin users', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: PlatformAdminScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
    expect(find.text('Not Allowed'), findsOneWidget);
  });

  test(
    'SupabaseAuthRepository handles signup OTP flow (register -> resend -> verify)',
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(server.close);
        final requests = <String>[];
        server.listen((req) async {
          final body = await utf8.decoder.bind(req).join();
          requests.add('${req.method} ${req.uri.path} $body');
          req.response.headers.contentType = ContentType.json;
          if (req.uri.path == '/auth/v1/settings') {
            req.response.write(jsonEncode({'mailer_autoconfirm': false}));
          } else if (req.uri.path == '/auth/v1/user') {
            req.response.write(
              jsonEncode({
                'id': '00000000-0000-4000-8000-000000000001',
                'email': 'test@example.com',
                'user_metadata': {
                  'full_name': 'Test User',
                  'mobile': '+919876543210',
                  'preferred_language': 'en',
                },
              }),
            );
          } else if (req.uri.path == '/auth/v1/signup') {
            req.response.write(
              jsonEncode({
                'user': {
                  'id': '00000000-0000-4000-8000-000000000001',
                  'email': 'test@example.com',
                  'identities': [
                    {'id': 'id-1'},
                  ],
                },
              }),
            );
          } else if (req.uri.path == '/auth/v1/resend') {
            req.response.write('{}');
          } else if (req.uri.path == '/auth/v1/verify') {
            req.response.write(
              jsonEncode({
                'access_token': 'jwt-access',
                'refresh_token': 'jwt-refresh',
                'user': {
                  'id': '00000000-0000-4000-8000-000000000001',
                  'email': 'test@example.com',
                  'user_metadata': {
                    'full_name': 'Test User',
                    'mobile': '+919876543210',
                    'preferred_language': 'en',
                  },
                },
              }),
            );
          } else if (req.uri.path == '/rest/v1/profiles') {
            if (req.method == 'GET') {
              req.response.write(
                jsonEncode([
                  {
                    'id': '00000000-0000-4000-8000-000000000001',
                    'full_name': 'Test User',
                    'mobile': '+919876543210',
                    'email': 'test@example.com',
                    'preferred_language': 'en',
                    'platform_role': 'USER',
                    'status': 'ACTIVE',
                  },
                ]),
              );
            } else {
              req.response.write('[]');
            }
          }
          await req.response.close();
        });

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final env = BackendEnvironment(
          mode: BackendMode.hybrid,
          apiUrl: '',
          supabaseUrl: 'http://127.0.0.1:${server.port}',
          supabaseAnonKey: 'anon-test-key',
          developmentApiUrl: '',
          stagingApiUrl: '',
          productionApiUrl: '',
          environmentName: 'test',
        );
        final store = _MemorySessionStore();
        final client = SupabaseHttpClient(env, store);
        final repo = SupabaseAuthRepository(client, store, prefs);

        await expectLater(
          repo.register(
            const RegistrationDraft(
              fullName: 'Test User',
              countryCode: '+91',
              mobile: '9876543210',
              email: 'test@example.com',
              preferredLanguage: 'en',
              password: 'Password1',
              acceptedTerms: true,
              acceptedPrivacy: true,
              spiritualUpdates: false,
            ),
          ),
          throwsA(
            isA<AuthFailure>().having(
              (e) => e.code,
              'code',
              'emailConfirmationRequired',
            ),
          ),
        );

        requests.clear();
        await expectLater(
          repo.register(
            const RegistrationDraft(
              fullName: 'Mobile Only',
              countryCode: '+91',
              mobile: '9876543210',
              email: '',
              preferredLanguage: 'en',
              password: 'Password1',
              acceptedTerms: true,
              acceptedPrivacy: true,
              spiritualUpdates: false,
            ),
          ),
          throwsA(
            isA<AuthFailure>().having(
              (e) => e.code,
              'code',
              'emailRequiredForCloudSignup',
            ),
          ),
        );
        expect(
          requests.any((r) => r.contains('POST /auth/v1/signup')),
          isFalse,
        );

        await repo.resendSignupOtp();
        final session = await repo.verifySignupOtp('123456');

        expect(session.isAuthenticated, isTrue);
        expect(session.user?.email, 'test@example.com');

        final callbackResult = await repo.handleAuthCallbackUri(
          Uri.parse(
            'digimala://auth-callback#access_token=dl-access&refresh_token=dl-refresh&type=signup',
          ),
        );
        expect(callbackResult.session?.isAuthenticated, isTrue);
        expect(callbackResult.isRecovery, isFalse);
        expect(
          requests.any(
            (r) => r.contains('POST /auth/v1/resend') && r.contains('"signup"'),
          ),
          isTrue,
        );
        expect(
          requests.any(
            (r) =>
                r.contains('POST /auth/v1/verify') &&
                r.contains('"signup"') &&
                r.contains('"123456"'),
          ),
          isTrue,
        );
      }, _DirectHttpOverrides());
    },
  );

  testWidgets('OtpVerificationScreen accepts 4 to 8 digit codes for signup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: OtpVerificationScreen(
            changeRoute: '/auth/register',
            purpose: 'signup',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '12345678');
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, 8);
    expect(field.controller?.text, '12345678');
  });
}
