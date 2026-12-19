enum VoiceLanguage {
  hindi('hi-IN'),
  gujarati('gu-IN'),
  english('en-IN');

  const VoiceLanguage(this.locale);
  final String locale;
}

enum SpeakInterval {
  everyBead(1),
  every5(5),
  every10(10),
  completeOnly(0);

  const SpeakInterval(this.count);
  final int count;

  bool shouldSpeak(int bead, bool completed) {
    if (this == SpeakInterval.completeOnly) return completed;
    return bead > 0 && bead % count == 0;
  }
}

class JapDefinition {
  const JapDefinition({
    required this.id,
    required this.name,
    required this.mantraText,
    required this.beadTarget,
    required this.voiceLanguage,
    this.isCustom = false,
    this.voiceEnabled = true,
    this.voiceId,
    this.voiceSpeed = 0.45,
    this.volume = 1,
    this.speakInterval = SpeakInterval.everyBead,
    this.vibrationEnabled = true,
  });

  final String id;
  final String name;
  final String mantraText;
  final int beadTarget;
  final VoiceLanguage voiceLanguage;
  final bool isCustom;
  final bool voiceEnabled;
  final String? voiceId;
  final double voiceSpeed;
  final double volume;
  final SpeakInterval speakInterval;
  final bool vibrationEnabled;

  static const builtIns = <JapDefinition>[
    JapDefinition(
      id: 'ram_naam',
      name: 'Ram Naam',
      mantraText: 'राम',
      beadTarget: 108,
      voiceLanguage: VoiceLanguage.hindi,
    ),
    JapDefinition(
      id: 'om_namah_shivaya',
      name: 'Om Namah Shivaya',
      mantraText: 'ओम नमः शिवाय',
      beadTarget: 108,
      voiceLanguage: VoiceLanguage.hindi,
    ),
    JapDefinition(
      id: 'gayatri',
      name: 'Gayatri Mantra',
      mantraText: 'ओम भूर् भुवः स्वः',
      beadTarget: 108,
      voiceLanguage: VoiceLanguage.hindi,
    ),
    JapDefinition(
      id: 'hare_krishna',
      name: 'Hare Krishna',
      mantraText: 'हरे कृष्ण हरे कृष्ण',
      beadTarget: 108,
      voiceLanguage: VoiceLanguage.hindi,
    ),
  ];

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'mantraText': mantraText,
    'beadTarget': beadTarget,
    'voiceLanguage': voiceLanguage.name,
    'isCustom': isCustom,
    'voiceEnabled': voiceEnabled,
    'voiceId': voiceId,
    'voiceSpeed': voiceSpeed,
    'volume': volume,
    'speakInterval': speakInterval.name,
    'vibrationEnabled': vibrationEnabled,
  };

  factory JapDefinition.fromJson(Map<String, Object?> json) {
    final id = (json['id'] as String? ?? '').trim();
    final name = (json['name'] as String? ?? '').trim();
    final text = (json['mantraText'] as String? ?? '').trim();
    final target = (json['beadTarget'] as num?)?.toInt() ?? 108;
    if (id.isEmpty || name.isEmpty || text.isEmpty || target <= 0) {
      throw const FormatException('Invalid jap');
    }
    return JapDefinition(
      id: id,
      name: name,
      mantraText: text,
      beadTarget: target.clamp(1, 10000),
      voiceLanguage: VoiceLanguage.values.firstWhere(
        (value) => value.name == json['voiceLanguage'],
        orElse: () => VoiceLanguage.hindi,
      ),
      isCustom: true,
      voiceEnabled: json['voiceEnabled'] as bool? ?? true,
      voiceId: json['voiceId'] as String?,
      voiceSpeed: ((json['voiceSpeed'] as num?)?.toDouble() ?? 0.45).clamp(
        0.2,
        0.7,
      ),
      volume: ((json['volume'] as num?)?.toDouble() ?? 1).clamp(0, 1),
      speakInterval: SpeakInterval.values.firstWhere(
        (value) => value.name == json['speakInterval'],
        orElse: () => SpeakInterval.everyBead,
      ),
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
    );
  }

  JapDefinition copyWith({
    String? id,
    String? name,
    String? mantraText,
    int? beadTarget,
    VoiceLanguage? voiceLanguage,
    bool? voiceEnabled,
    String? voiceId,
    bool clearVoiceId = false,
    double? voiceSpeed,
    double? volume,
    SpeakInterval? speakInterval,
    bool? vibrationEnabled,
  }) => JapDefinition(
    id: id ?? this.id,
    name: name ?? this.name,
    mantraText: mantraText ?? this.mantraText,
    beadTarget: beadTarget ?? this.beadTarget,
    voiceLanguage: voiceLanguage ?? this.voiceLanguage,
    isCustom: isCustom,
    voiceEnabled: voiceEnabled ?? this.voiceEnabled,
    voiceId: clearVoiceId ? null : voiceId ?? this.voiceId,
    voiceSpeed: voiceSpeed ?? this.voiceSpeed,
    volume: volume ?? this.volume,
    speakInterval: speakInterval ?? this.speakInterval,
    vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
  );
}
