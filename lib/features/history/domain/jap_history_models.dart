import '../../mala/domain/jap_models.dart';

enum JapSessionType { personal, workspace }

enum HistoryFilter { all, personal, workspace, completed }

enum DashboardPeriod { today, sevenDays, thirtyDays, all }

class JapHistoryEntry {
  const JapHistoryEntry({
    required this.id,
    required this.japId,
    required this.japName,
    required this.mantraText,
    required this.beadTarget,
    required this.totalJap,
    required this.completedMalas,
    required this.durationMs,
    required this.startedAt,
    required this.endedAt,
    required this.sessionType,
    required this.voiceLanguage,
    this.voiceId,
    this.workspaceId,
  });

  final String id;
  final String japId;
  final String japName;
  final String mantraText;
  final int beadTarget;
  final int totalJap;
  final int completedMalas;
  final int durationMs;
  final DateTime startedAt;
  final DateTime endedAt;
  final JapSessionType sessionType;
  final VoiceLanguage? voiceLanguage;
  final String? voiceId;
  final String? workspaceId;

  Duration get duration => Duration(milliseconds: durationMs);
  bool get isCompleted => completedMalas > 0 || totalJap >= beadTarget;

  JapDefinition get japDefinition => JapDefinition(
    id: japId,
    name: japName,
    mantraText: mantraText,
    beadTarget: beadTarget,
    voiceLanguage: voiceLanguage ?? VoiceLanguage.hindi,
    isCustom: !JapDefinition.builtIns.any((item) => item.id == japId),
    voiceEnabled: voiceLanguage != null,
    voiceId: voiceId,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'japId': japId,
    'japName': japName,
    'mantraText': mantraText,
    'beadTarget': beadTarget,
    'totalJap': totalJap,
    'completedMalas': completedMalas,
    'durationMs': durationMs,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'sessionType': sessionType.name,
    'voiceLanguage': voiceLanguage?.name,
    'voiceId': voiceId,
    'workspaceId': workspaceId,
  };

  factory JapHistoryEntry.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final startedAt = DateTime.tryParse(json['startedAt'] as String? ?? '');
    final endedAt = DateTime.tryParse(json['endedAt'] as String? ?? '');
    final total = (json['totalJap'] as num?)?.toInt() ?? 0;
    if (id.isEmpty || startedAt == null || endedAt == null || total <= 0) {
      throw const FormatException('Invalid history entry');
    }
    return JapHistoryEntry(
      id: id,
      japId: json['japId'] as String? ?? 'ram_naam',
      japName: json['japName'] as String? ?? 'Ram Naam',
      mantraText: json['mantraText'] as String? ?? 'राम',
      beadTarget: ((json['beadTarget'] as num?)?.toInt() ?? 108).clamp(
        1,
        10000,
      ),
      totalJap: total.clamp(1, 100000000),
      completedMalas: ((json['completedMalas'] as num?)?.toInt() ?? 0).clamp(
        0,
        1000000,
      ),
      durationMs: ((json['durationMs'] as num?)?.toInt() ?? 0).clamp(
        0,
        100000000000,
      ),
      startedAt: startedAt,
      endedAt: endedAt,
      sessionType: JapSessionType.values.firstWhere(
        (value) => value.name == json['sessionType'],
        orElse: () => JapSessionType.personal,
      ),
      voiceLanguage: VoiceLanguage.values.cast<VoiceLanguage?>().firstWhere(
        (value) => value?.name == json['voiceLanguage'],
        orElse: () => null,
      ),
      voiceId: json['voiceId'] as String?,
      workspaceId: json['workspaceId'] as String?,
    );
  }
}

class PersonalStatistics {
  const PersonalStatistics({
    required this.todayJap,
    required this.totalJap,
    required this.totalMalas,
    required this.currentStreak,
    required this.bestStreak,
    required this.duration,
    required this.dailyTarget,
    required this.sevenDayTotals,
  });

  final int todayJap;
  final int totalJap;
  final int totalMalas;
  final int currentStreak;
  final int bestStreak;
  final Duration duration;
  final int dailyTarget;
  final List<int> sevenDayTotals;

  double get targetProgress =>
      dailyTarget <= 0 ? 0 : (todayJap / dailyTarget).clamp(0, 1);
}
