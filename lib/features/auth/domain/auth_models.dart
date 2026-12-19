enum AuthSessionStatus { unauthenticated, authenticated, guest }

enum AuthIdentifierType { mobile, email }

enum PlatformRole { user, superAdmin }

class AuthUserProfile {
  const AuthUserProfile({
    required this.fullName,
    required this.mobile,
    required this.preferredLanguage,
    this.id,
    this.email,
    this.platformRole = PlatformRole.user,
  });

  final String? id;
  final String fullName;
  final String mobile;
  final String? email;
  final String preferredLanguage;
  final PlatformRole platformRole;

  String get displayIdentifier => email?.isNotEmpty == true ? email! : mobile;
  bool get isSuperAdmin => platformRole == PlatformRole.superAdmin;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'DM';
    }
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'mobile': mobile,
      'email': email,
      'preferredLanguage': preferredLanguage,
      'platformRole': platformRole.name,
    };
  }

  factory AuthUserProfile.fromJson(Map<String, Object?> json) {
    return AuthUserProfile(
      id: _optionalString(json['id']),
      fullName: json['fullName'] as String? ?? 'DigiMala User',
      mobile: json['mobile'] as String? ?? '',
      email: json['email'] as String?,
      preferredLanguage: json['preferredLanguage'] as String? ?? 'en',
      platformRole: _platformRoleFromJson(json['platformRole']),
    );
  }
}

String? _optionalString(Object? value) {
  final text = value as String?;
  return text == null || text.trim().isEmpty ? null : text.trim();
}

PlatformRole _platformRoleFromJson(Object? value) {
  final text = (value as String? ?? '').trim();
  return text == 'SUPER_ADMIN' || text == 'superAdmin'
      ? PlatformRole.superAdmin
      : PlatformRole.user;
}

class AuthSession {
  const AuthSession._({required this.status, this.user});

  const AuthSession.unauthenticated()
    : this._(status: AuthSessionStatus.unauthenticated);

  const AuthSession.guest() : this._(status: AuthSessionStatus.guest);

  const AuthSession.authenticated(AuthUserProfile user)
    : this._(status: AuthSessionStatus.authenticated, user: user);

  final AuthSessionStatus status;
  final AuthUserProfile? user;

  bool get canOpenMainApp =>
      status == AuthSessionStatus.authenticated ||
      status == AuthSessionStatus.guest;

  bool get isAuthenticated => status == AuthSessionStatus.authenticated;
  bool get isGuest => status == AuthSessionStatus.guest;
}

class RegistrationDraft {
  const RegistrationDraft({
    required this.fullName,
    required this.countryCode,
    required this.mobile,
    required this.email,
    required this.preferredLanguage,
    required this.password,
    required this.acceptedTerms,
    required this.acceptedPrivacy,
    required this.spiritualUpdates,
  });

  final String fullName;
  final String countryCode;
  final String mobile;
  final String email;
  final String preferredLanguage;
  final String password;
  final bool acceptedTerms;
  final bool acceptedPrivacy;
  final bool spiritualUpdates;

  String get normalizedMobile => '$countryCode$mobile';
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final String code;
}
