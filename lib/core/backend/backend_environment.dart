enum BackendMode { local, remote, hybrid }

class BackendEnvironment {
  const BackendEnvironment({
    required this.mode,
    required this.apiUrl,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.developmentApiUrl,
    required this.stagingApiUrl,
    required this.productionApiUrl,
    required this.environmentName,
  });

  final BackendMode mode;
  final String apiUrl;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String developmentApiUrl;
  final String stagingApiUrl;
  final String productionApiUrl;
  final String environmentName;

  static const current = BackendEnvironment(
    mode: _mode,
    apiUrl: String.fromEnvironment('DIGIMALA_API_URL', defaultValue: ''),
    supabaseUrl: String.fromEnvironment('SUPABASE_URL', defaultValue: ''),
    supabaseAnonKey: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: '',
    ),
    developmentApiUrl: String.fromEnvironment(
      'DIGIMALA_DEV_API_URL',
      defaultValue: '',
    ),
    stagingApiUrl: String.fromEnvironment(
      'DIGIMALA_STAGING_API_URL',
      defaultValue: '',
    ),
    productionApiUrl: String.fromEnvironment(
      'DIGIMALA_PROD_API_URL',
      defaultValue: '',
    ),
    environmentName: String.fromEnvironment(
      'DIGIMALA_ENV',
      defaultValue: 'development',
    ),
  );

  static const _rawMode = String.fromEnvironment(
    'DIGIMALA_BACKEND_MODE',
    defaultValue: 'LOCAL',
  );

  static const BackendMode _mode = _rawMode == 'REMOTE'
      ? BackendMode.remote
      : _rawMode == 'HYBRID'
      ? BackendMode.hybrid
      : BackendMode.local;

  Uri get baseUri {
    final url = apiUrl.isNotEmpty
        ? apiUrl
        : switch (environmentName) {
            'production' => productionApiUrl,
            'staging' => stagingApiUrl,
            _ => developmentApiUrl,
          };
    return Uri.parse(url);
  }

  bool get hasRemoteEndpoint => baseUri.hasScheme && baseUri.host.isNotEmpty;

  bool get canUseRemote => mode != BackendMode.local && hasRemoteEndpoint;

  Uri get supabaseUri => Uri.parse(supabaseUrl);

  bool get hasSupabaseClientConfig =>
      supabaseUri.hasScheme &&
      supabaseUri.host.isNotEmpty &&
      supabaseAnonKey.trim().isNotEmpty;

  bool get canUseSupabase =>
      mode != BackendMode.local && hasSupabaseClientConfig;
}
