enum ContentCategory {
  mantra,
  aarti,
  chalisa,
  bhajan,
  shlok,
  stotra,
  katha,
  scripture,
  quote,
  audio,
  video,
}

/// Content language is independent of the app's UI language — a Gujarati
/// speaker can still read a Sanskrit shlok.
enum ContentLanguage { english, hindi, gujarati, sanskrit, other }

enum ContentStatus { active, hidden, draft }

T _enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

DateTime _dateOf(Object? raw) =>
    DateTime.tryParse(raw as String? ?? '') ?? DateTime.now();

String? _optionalText(Object? raw) {
  final value = (raw as String?)?.trim();
  return value == null || value.isEmpty ? null : value;
}

/// Text categories get the calm reading view; the rest use a simpler card.
const textReadingCategories = <ContentCategory>{
  ContentCategory.aarti,
  ContentCategory.chalisa,
  ContentCategory.shlok,
  ContentCategory.stotra,
  ContentCategory.katha,
  ContentCategory.scripture,
};

class SpiritualContent {
  const SpiritualContent({
    required this.id,
    required this.title,
    required this.category,
    required this.language,
    required this.isOfficial,
    required this.createdAt,
    required this.updatedAt,
    this.workspaceId,
    this.deityOrTopic,
    this.shortDescription,
    this.textContent,
    this.imagePath,
    this.audioPath,
    this.videoUrl,
    this.durationSeconds,
    this.sourceName,
    this.speakerName,
    this.isFeatured = false,
    this.status = ContentStatus.active,
    this.createdBy,
  });

  final String id;

  /// Null for DigiMala's own sample library; set for workspace-added content.
  /// This is the single field that separates the two content scopes.
  final String? workspaceId;
  final String title;
  final ContentCategory category;
  final ContentLanguage language;
  final String? deityOrTopic;
  final String? shortDescription;
  final String? textContent;
  final String? imagePath;
  final String? audioPath;
  final String? videoUrl;
  final int? durationSeconds;

  /// Credit line such as a publisher or website. Kept distinct from
  /// [speakerName] — a source is not the same as who is singing/speaking.
  final String? sourceName;

  /// Singer, speaker or guru named as performing this recording. Purely
  /// descriptive metadata the uploader provides — the app never verifies it
  /// and never synthesizes a voice from it.
  final String? speakerName;

  /// True for DigiMala's curated sample content; workspace-added content is
  /// never official.
  final bool isOfficial;
  final bool isFeatured;
  final ContentStatus status;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isWorkspaceContent => workspaceId != null;
  bool get isActive => status == ContentStatus.active;
  bool get isDraft => status == ContentStatus.draft;
  bool get canStartJap =>
      category == ContentCategory.mantra && (textContent?.isNotEmpty ?? false);
  bool get isTextReading =>
      textReadingCategories.contains(category) &&
      (textContent?.isNotEmpty ?? false);

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'title': title,
    'category': category.name,
    'language': language.name,
    'deityOrTopic': deityOrTopic,
    'shortDescription': shortDescription,
    'textContent': textContent,
    'imagePath': imagePath,
    'audioPath': audioPath,
    'videoUrl': videoUrl,
    'durationSeconds': durationSeconds,
    'sourceName': sourceName,
    'speakerName': speakerName,
    'isOfficial': isOfficial,
    'isFeatured': isFeatured,
    'status': status.name,
    'createdBy': createdBy,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory SpiritualContent.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final title = (json['title'] as String? ?? '').trim();
    if (id.isEmpty || title.isEmpty) {
      throw const FormatException('Invalid content');
    }
    return SpiritualContent(
      id: id,
      workspaceId: _optionalText(json['workspaceId']),
      title: title,
      category: _enumOf(
        ContentCategory.values,
        json['category'],
        ContentCategory.quote,
      ),
      language: _enumOf(
        ContentLanguage.values,
        json['language'],
        ContentLanguage.other,
      ),
      deityOrTopic: _optionalText(json['deityOrTopic']),
      shortDescription: _optionalText(json['shortDescription']),
      textContent: _optionalText(json['textContent']),
      imagePath: _optionalText(json['imagePath']),
      audioPath: _optionalText(json['audioPath']),
      videoUrl: _optionalText(json['videoUrl']),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      sourceName: _optionalText(json['sourceName']),
      speakerName: _optionalText(json['speakerName']),
      isOfficial: json['isOfficial'] as bool? ?? false,
      isFeatured: json['isFeatured'] as bool? ?? false,
      status: _enumOf(
        ContentStatus.values,
        json['status'],
        ContentStatus.active,
      ),
      createdBy: _optionalText(json['createdBy']),
      createdAt: _dateOf(json['createdAt']),
      updatedAt: _dateOf(json['updatedAt']),
    );
  }

  SpiritualContent copyWith({
    String? title,
    ContentCategory? category,
    ContentLanguage? language,
    String? deityOrTopic,
    String? shortDescription,
    String? textContent,
    String? imagePath,
    bool clearImagePath = false,
    String? audioPath,
    bool clearAudioPath = false,
    String? videoUrl,
    bool clearVideoUrl = false,
    int? durationSeconds,
    String? sourceName,
    String? speakerName,
    bool? isFeatured,
    ContentStatus? status,
    DateTime? updatedAt,
  }) => SpiritualContent(
    id: id,
    workspaceId: workspaceId,
    title: title ?? this.title,
    category: category ?? this.category,
    language: language ?? this.language,
    deityOrTopic: deityOrTopic ?? this.deityOrTopic,
    shortDescription: shortDescription ?? this.shortDescription,
    textContent: textContent ?? this.textContent,
    imagePath: clearImagePath ? null : imagePath ?? this.imagePath,
    audioPath: clearAudioPath ? null : audioPath ?? this.audioPath,
    videoUrl: clearVideoUrl ? null : videoUrl ?? this.videoUrl,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    sourceName: sourceName ?? this.sourceName,
    speakerName: speakerName ?? this.speakerName,
    isOfficial: isOfficial,
    isFeatured: isFeatured ?? this.isFeatured,
    status: status ?? this.status,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

/// One member's bookmark. Local-device scoped, like jap history — this app
/// has one signed-in identity per device, not per-workspace saved lists.
class SavedContentEntry {
  const SavedContentEntry({required this.contentId, required this.savedAt});

  final String contentId;
  final DateTime savedAt;

  Map<String, Object?> toJson() => {
    'contentId': contentId,
    'savedAt': savedAt.toIso8601String(),
  };

  factory SavedContentEntry.fromJson(Map<String, Object?> json) {
    final contentId = json['contentId'] as String? ?? '';
    if (contentId.isEmpty) {
      throw const FormatException('Invalid saved entry');
    }
    return SavedContentEntry(
      contentId: contentId,
      savedAt: _dateOf(json['savedAt']),
    );
  }
}

/// Font size / line spacing for the calm reading view. Theme (light/dark)
/// intentionally reuses the app's existing theme controller rather than
/// duplicating it here.
class ReadingPreferences {
  const ReadingPreferences({this.fontScale = 1.0, this.lineSpacingScale = 1.0});

  final double fontScale;
  final double lineSpacingScale;

  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.8;

  Map<String, Object?> toJson() => {
    'fontScale': fontScale,
    'lineSpacingScale': lineSpacingScale,
  };

  factory ReadingPreferences.fromJson(Map<String, Object?> json) =>
      ReadingPreferences(
        fontScale: ((json['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(
          minFontScale,
          maxFontScale,
        ),
        lineSpacingScale:
            ((json['lineSpacingScale'] as num?)?.toDouble() ?? 1.0).clamp(
              0.8,
              2.0,
            ),
      );

  ReadingPreferences copyWith({double? fontScale, double? lineSpacingScale}) =>
      ReadingPreferences(
        fontScale: (fontScale ?? this.fontScale).clamp(
          minFontScale,
          maxFontScale,
        ),
        lineSpacingScale: (lineSpacingScale ?? this.lineSpacingScale).clamp(
          0.8,
          2.0,
        ),
      );
}

enum LibraryFilterScope { all, digimala, workspace, saved }
