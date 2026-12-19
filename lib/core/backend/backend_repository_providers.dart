import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../preferences/app_preferences.dart';
import '../sync/sync_controller.dart';
import 'api_client.dart';
import 'backend_auth_repository.dart';
import 'backend_session_store.dart';
import 'repository_contracts.dart';
import 'supabase_auth_repository.dart';
import 'supabase_client.dart';

final backendSessionStoreProvider = Provider<BackendSessionStore>((ref) {
  return const BackendSessionStore(FlutterSecureStorage());
});

final supabaseHttpClientProvider = Provider<SupabaseHttpClient>((ref) {
  return SupabaseHttpClient(
    ref.watch(backendEnvironmentProvider),
    ref.watch(backendSessionStoreProvider),
  );
});

final supabaseAuthRepositoryProvider = Provider<SupabaseAuthRepository?>((ref) {
  final environment = ref.watch(backendEnvironmentProvider);
  if (!environment.canUseSupabase) return null;
  return SupabaseAuthRepository(
    ref.watch(supabaseHttpClientProvider),
    ref.watch(backendSessionStoreProvider),
    ref.watch(sharedPreferencesProvider),
  );
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final store = ref.watch(backendSessionStoreProvider);
  final environment = ref.watch(backendEnvironmentProvider);
  return ApiClient(
    environment: environment,
    accessTokenProvider: store.readAccessToken,
    refreshSession: () async {
      if (!environment.canUseRemote) return null;
      final repo = HttpBackendAuthRepository(
        ApiClient(
          environment: environment,
          accessTokenProvider: store.readAccessToken,
        ),
        store,
      );
      await repo.refreshSession();
      return store.readAccessToken();
    },
  );
});

final backendAuthRepositoryProvider = Provider<BackendAuthRepository?>((ref) {
  final environment = ref.watch(backendEnvironmentProvider);
  if (!environment.canUseRemote) return null;
  return HttpBackendAuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(backendSessionStoreProvider),
  );
});
