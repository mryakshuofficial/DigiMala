enum WorkspaceType { mandir, sanstha, trust, ashram, group, family, other }

enum WorkspaceJoiningMode { autoEntry, adminApproval, inviteOnly }

enum WorkspaceRole { owner, admin, moderator, member }

enum WorkspaceStatus { active, draft, archived }

class SpiritualWorkspace {
  const SpiritualWorkspace({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    required this.primaryLanguage,
    required this.joiningMode,
    required this.allowCodeJoin,
    required this.allowQrJoin,
    required this.showMemberCount,
    required this.showJapCount,
    required this.ownerId,
    required this.ownerName,
    required this.ownerRole,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    this.shortName,
    this.description,
    this.logoPath,
    this.coverImagePath,
    this.entranceImagePath,
    this.address,
    this.city,
    this.state,
    this.country,
    this.pincode,
    this.landmark,
    this.mainDeityOrFocus,
    this.founderName,
    this.leaderName,
    this.establishmentYear,
    this.contactMobile,
    this.email,
    this.website,
    this.openingTime,
    this.closingTime,
    this.memberLimit,
  });

  final String id;
  final String code;
  final String name;
  final String? shortName;
  final WorkspaceType type;
  final String primaryLanguage;
  final String? description;
  final String? logoPath;
  final String? coverImagePath;
  final String? entranceImagePath;
  final String? address;
  final String? city;
  final String? state;
  final String? country;
  final String? pincode;
  final String? landmark;
  final String? mainDeityOrFocus;
  final String? founderName;
  final String? leaderName;
  final int? establishmentYear;
  final String? contactMobile;
  final String? email;
  final String? website;
  final String? openingTime;
  final String? closingTime;
  final WorkspaceJoiningMode joiningMode;
  final bool allowCodeJoin;
  final bool allowQrJoin;
  final bool showMemberCount;
  final bool showJapCount;
  final int? memberLimit;
  final String ownerId;
  final String ownerName;
  final WorkspaceRole ownerRole;
  final DateTime createdAt;
  final DateTime updatedAt;
  final WorkspaceStatus status;

  String get formattedCode => code.replaceAllMapped(
    RegExp(r'(\d{4})(?=\d)'),
    (match) => '${match.group(1)} ',
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'shortName': shortName,
    'type': type.name,
    'primaryLanguage': primaryLanguage,
    'description': description,
    'logoPath': logoPath,
    'coverImagePath': coverImagePath,
    'entranceImagePath': entranceImagePath,
    'address': address,
    'city': city,
    'state': state,
    'country': country,
    'pincode': pincode,
    'landmark': landmark,
    'mainDeityOrFocus': mainDeityOrFocus,
    'founderName': founderName,
    'leaderName': leaderName,
    'establishmentYear': establishmentYear,
    'contactMobile': contactMobile,
    'email': email,
    'website': website,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'joiningMode': joiningMode.name,
    'allowCodeJoin': allowCodeJoin,
    'allowQrJoin': allowQrJoin,
    'showMemberCount': showMemberCount,
    'showJapCount': showJapCount,
    'memberLimit': memberLimit,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'ownerRole': ownerRole.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'status': status.name,
  };

  factory SpiritualWorkspace.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final code = json['code'] as String? ?? '';
    final name = (json['name'] as String? ?? '').trim();
    if (id.isEmpty || !RegExp(r'^\d{16}$').hasMatch(code) || name.isEmpty) {
      throw const FormatException('Invalid workspace');
    }
    return SpiritualWorkspace(
      id: id,
      code: code,
      name: name,
      shortName: json['shortName'] as String?,
      type: WorkspaceType.values.firstWhere(
        (value) => value.name == json['type'],
        orElse: () => WorkspaceType.other,
      ),
      primaryLanguage: json['primaryLanguage'] as String? ?? 'en',
      description: json['description'] as String?,
      logoPath: json['logoPath'] as String?,
      coverImagePath: json['coverImagePath'] as String?,
      entranceImagePath: json['entranceImagePath'] as String?,
      address: json['address'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      country: json['country'] as String?,
      pincode: json['pincode'] as String?,
      landmark: json['landmark'] as String?,
      mainDeityOrFocus: json['mainDeityOrFocus'] as String?,
      founderName: json['founderName'] as String?,
      leaderName: json['leaderName'] as String?,
      establishmentYear: (json['establishmentYear'] as num?)?.toInt(),
      contactMobile: json['contactMobile'] as String?,
      email: json['email'] as String?,
      website: json['website'] as String?,
      openingTime: json['openingTime'] as String?,
      closingTime: json['closingTime'] as String?,
      joiningMode: WorkspaceJoiningMode.values.firstWhere(
        (value) => value.name == json['joiningMode'],
        orElse: () => WorkspaceJoiningMode.adminApproval,
      ),
      allowCodeJoin: json['allowCodeJoin'] as bool? ?? true,
      allowQrJoin: json['allowQrJoin'] as bool? ?? true,
      showMemberCount: json['showMemberCount'] as bool? ?? true,
      showJapCount: json['showJapCount'] as bool? ?? true,
      memberLimit: (json['memberLimit'] as num?)?.toInt(),
      ownerId: json['ownerId'] as String? ?? 'local-owner',
      ownerName: json['ownerName'] as String? ?? 'DigiMala User',
      ownerRole: WorkspaceRole.values.firstWhere(
        (value) => value.name == json['ownerRole'],
        orElse: () => WorkspaceRole.owner,
      ),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      status: WorkspaceStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => WorkspaceStatus.active,
      ),
    );
  }

  SpiritualWorkspace copyWith({
    String? code,
    String? name,
    String? shortName,
    String? description,
    String? logoPath,
    bool clearLogoPath = false,
    String? coverImagePath,
    bool clearCoverImagePath = false,
    String? entranceImagePath,
    bool clearEntranceImagePath = false,
    String? address,
    String? city,
    String? state,
    String? country,
    String? pincode,
    String? landmark,
    String? contactMobile,
    String? email,
    String? website,
    WorkspaceJoiningMode? joiningMode,
    bool? allowCodeJoin,
    bool? allowQrJoin,
    bool? showMemberCount,
    bool? showJapCount,
    int? memberLimit,
    DateTime? updatedAt,
  }) => SpiritualWorkspace(
    id: id,
    code: code ?? this.code,
    name: name ?? this.name,
    shortName: shortName ?? this.shortName,
    type: type,
    primaryLanguage: primaryLanguage,
    description: description ?? this.description,
    logoPath: clearLogoPath ? null : logoPath ?? this.logoPath,
    coverImagePath: clearCoverImagePath
        ? null
        : coverImagePath ?? this.coverImagePath,
    entranceImagePath: clearEntranceImagePath
        ? null
        : entranceImagePath ?? this.entranceImagePath,
    address: address ?? this.address,
    city: city ?? this.city,
    state: state ?? this.state,
    country: country ?? this.country,
    pincode: pincode ?? this.pincode,
    landmark: landmark ?? this.landmark,
    mainDeityOrFocus: mainDeityOrFocus,
    founderName: founderName,
    leaderName: leaderName,
    establishmentYear: establishmentYear,
    contactMobile: contactMobile ?? this.contactMobile,
    email: email ?? this.email,
    website: website ?? this.website,
    openingTime: openingTime,
    closingTime: closingTime,
    joiningMode: joiningMode ?? this.joiningMode,
    allowCodeJoin: allowCodeJoin ?? this.allowCodeJoin,
    allowQrJoin: allowQrJoin ?? this.allowQrJoin,
    showMemberCount: showMemberCount ?? this.showMemberCount,
    showJapCount: showJapCount ?? this.showJapCount,
    memberLimit: memberLimit ?? this.memberLimit,
    ownerId: ownerId,
    ownerName: ownerName,
    ownerRole: ownerRole,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
    status: status,
  );
}

class WorkspaceDraft {
  const WorkspaceDraft({
    this.step = 0,
    this.type,
    this.name = '',
    this.shortName = '',
    this.primaryLanguage = 'en',
    this.description = '',
    this.logoPath,
    this.coverImagePath,
    this.entranceImagePath,
    this.address = '',
    this.city = '',
    this.state = '',
    this.country = '',
    this.pincode = '',
    this.landmark = '',
    this.mainDeityOrFocus = '',
    this.founderName = '',
    this.leaderName = '',
    this.establishmentYear = '',
    this.contactMobile = '',
    this.email = '',
    this.website = '',
    this.openingTime = '',
    this.closingTime = '',
    this.joiningMode = WorkspaceJoiningMode.adminApproval,
    this.allowCodeJoin = true,
    this.allowQrJoin = true,
    this.showMemberCount = true,
    this.showJapCount = true,
    this.memberLimit = '',
  });

  final int step;
  final WorkspaceType? type;
  final String name;
  final String shortName;
  final String primaryLanguage;
  final String description;
  final String? logoPath;
  final String? coverImagePath;
  final String? entranceImagePath;
  final String address;
  final String city;
  final String state;
  final String country;
  final String pincode;
  final String landmark;
  final String mainDeityOrFocus;
  final String founderName;
  final String leaderName;
  final String establishmentYear;
  final String contactMobile;
  final String email;
  final String website;
  final String openingTime;
  final String closingTime;
  final WorkspaceJoiningMode joiningMode;
  final bool allowCodeJoin;
  final bool allowQrJoin;
  final bool showMemberCount;
  final bool showJapCount;
  final String memberLimit;

  bool get hasContent => type != null || name.trim().isNotEmpty || step > 0;

  Map<String, Object?> toJson() => {
    'step': step,
    'type': type?.name,
    'name': name,
    'shortName': shortName,
    'primaryLanguage': primaryLanguage,
    'description': description,
    'logoPath': logoPath,
    'coverImagePath': coverImagePath,
    'entranceImagePath': entranceImagePath,
    'address': address,
    'city': city,
    'state': state,
    'country': country,
    'pincode': pincode,
    'landmark': landmark,
    'mainDeityOrFocus': mainDeityOrFocus,
    'founderName': founderName,
    'leaderName': leaderName,
    'establishmentYear': establishmentYear,
    'contactMobile': contactMobile,
    'email': email,
    'website': website,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'joiningMode': joiningMode.name,
    'allowCodeJoin': allowCodeJoin,
    'allowQrJoin': allowQrJoin,
    'showMemberCount': showMemberCount,
    'showJapCount': showJapCount,
    'memberLimit': memberLimit,
  };

  factory WorkspaceDraft.fromJson(Map<String, Object?> json) => WorkspaceDraft(
    step: ((json['step'] as num?)?.toInt() ?? 0).clamp(0, 4),
    type: WorkspaceType.values.cast<WorkspaceType?>().firstWhere(
      (value) => value?.name == json['type'],
      orElse: () => null,
    ),
    name: json['name'] as String? ?? '',
    shortName: json['shortName'] as String? ?? '',
    primaryLanguage: json['primaryLanguage'] as String? ?? 'en',
    description: json['description'] as String? ?? '',
    logoPath: json['logoPath'] as String?,
    coverImagePath: json['coverImagePath'] as String?,
    entranceImagePath: json['entranceImagePath'] as String?,
    address: json['address'] as String? ?? '',
    city: json['city'] as String? ?? '',
    state: json['state'] as String? ?? '',
    country: json['country'] as String? ?? '',
    pincode: json['pincode'] as String? ?? '',
    landmark: json['landmark'] as String? ?? '',
    mainDeityOrFocus: json['mainDeityOrFocus'] as String? ?? '',
    founderName: json['founderName'] as String? ?? '',
    leaderName: json['leaderName'] as String? ?? '',
    establishmentYear: json['establishmentYear'] as String? ?? '',
    contactMobile: json['contactMobile'] as String? ?? '',
    email: json['email'] as String? ?? '',
    website: json['website'] as String? ?? '',
    openingTime: json['openingTime'] as String? ?? '',
    closingTime: json['closingTime'] as String? ?? '',
    joiningMode: WorkspaceJoiningMode.values.firstWhere(
      (value) => value.name == json['joiningMode'],
      orElse: () => WorkspaceJoiningMode.adminApproval,
    ),
    allowCodeJoin: json['allowCodeJoin'] as bool? ?? true,
    allowQrJoin: json['allowQrJoin'] as bool? ?? true,
    showMemberCount: json['showMemberCount'] as bool? ?? true,
    showJapCount: json['showJapCount'] as bool? ?? true,
    memberLimit: json['memberLimit'] as String? ?? '',
  );

  WorkspaceDraft copyWith({
    int? step,
    WorkspaceType? type,
    String? name,
    String? shortName,
    String? primaryLanguage,
    String? description,
    String? logoPath,
    bool clearLogoPath = false,
    String? coverImagePath,
    bool clearCoverImagePath = false,
    String? entranceImagePath,
    bool clearEntranceImagePath = false,
    String? address,
    String? city,
    String? state,
    String? country,
    String? pincode,
    String? landmark,
    String? mainDeityOrFocus,
    String? founderName,
    String? leaderName,
    String? establishmentYear,
    String? contactMobile,
    String? email,
    String? website,
    String? openingTime,
    String? closingTime,
    WorkspaceJoiningMode? joiningMode,
    bool? allowCodeJoin,
    bool? allowQrJoin,
    bool? showMemberCount,
    bool? showJapCount,
    String? memberLimit,
  }) => WorkspaceDraft(
    step: step ?? this.step,
    type: type ?? this.type,
    name: name ?? this.name,
    shortName: shortName ?? this.shortName,
    primaryLanguage: primaryLanguage ?? this.primaryLanguage,
    description: description ?? this.description,
    logoPath: clearLogoPath ? null : logoPath ?? this.logoPath,
    coverImagePath: clearCoverImagePath
        ? null
        : coverImagePath ?? this.coverImagePath,
    entranceImagePath: clearEntranceImagePath
        ? null
        : entranceImagePath ?? this.entranceImagePath,
    address: address ?? this.address,
    city: city ?? this.city,
    state: state ?? this.state,
    country: country ?? this.country,
    pincode: pincode ?? this.pincode,
    landmark: landmark ?? this.landmark,
    mainDeityOrFocus: mainDeityOrFocus ?? this.mainDeityOrFocus,
    founderName: founderName ?? this.founderName,
    leaderName: leaderName ?? this.leaderName,
    establishmentYear: establishmentYear ?? this.establishmentYear,
    contactMobile: contactMobile ?? this.contactMobile,
    email: email ?? this.email,
    website: website ?? this.website,
    openingTime: openingTime ?? this.openingTime,
    closingTime: closingTime ?? this.closingTime,
    joiningMode: joiningMode ?? this.joiningMode,
    allowCodeJoin: allowCodeJoin ?? this.allowCodeJoin,
    allowQrJoin: allowQrJoin ?? this.allowQrJoin,
    showMemberCount: showMemberCount ?? this.showMemberCount,
    showJapCount: showJapCount ?? this.showJapCount,
    memberLimit: memberLimit ?? this.memberLimit,
  );
}
