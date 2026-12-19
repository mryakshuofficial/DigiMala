import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferences/app_preferences.dart';
import '../domain/jap_models.dart';

final malaControllerProvider =
    NotifierProvider<MalaController, MalaSessionState>(MalaController.new);

class MalaController extends Notifier<MalaSessionState> {
  static const _storageKey = 'digimala.mala.active_session.v2';
  static const _legacyStorageKey = 'digimala.mala.active_session.v1';
  late final SharedPreferences _preferences;

  @override
  MalaSessionState build() {
    _preferences = ref.watch(sharedPreferencesProvider);
    return _restoreSession();
  }

  void countBead() {
    if (state.isPaused || state.completionPending) return;
    final now = DateTime.now();
    final nextBead = state.currentBead + 1;
    final completed = nextBead >= state.beadTarget;
    state = state.copyWith(
      currentBead: completed ? state.beadTarget : nextBead,
      completedMalas: state.completedMalas + (completed ? 1 : 0),
      totalJap: state.totalJap + 1,
      completionPending: completed,
      lastUpdatedAt: now,
    );
    persistNow();
  }

  void continueAfterCompletion() {
    state = state.copyWith(
      currentBead: 0,
      completionPending: false,
      lastUpdatedAt: DateTime.now(),
    );
    persistNow();
  }

  void togglePause() {
    final now = DateTime.now();
    state = state.isPaused
        ? state.copyWith(isPaused: false, resumedAt: now, lastUpdatedAt: now)
        : state.copyWith(
            isPaused: true,
            activeDurationMs: state.activeDuration(now).inMilliseconds,
            clearResumedAt: true,
            lastUpdatedAt: now,
          );
    persistNow();
  }

  void resetSession() => _startNewSession(state.selectedJap);

  void setSoundEnabled(bool value) {
    state = state.copyWith(soundEnabled: value, lastUpdatedAt: DateTime.now());
    persistNow();
  }

  void setVibrationEnabled(bool value) => updateSelectedJap(
    state.selectedJap.copyWith(vibrationEnabled: value),
    updateSession: false,
  );

  void setVoiceEnabled(bool value) => updateSelectedJap(
    state.selectedJap.copyWith(voiceEnabled: value),
    updateSession: false,
  );

  void setVoiceLanguage(VoiceLanguage value) => updateSelectedJap(
    state.selectedJap.copyWith(voiceLanguage: value, clearVoiceId: true),
    updateSession: false,
  );

  void setVoiceId(String? value) => updateSelectedJap(
    state.selectedJap.copyWith(voiceId: value, clearVoiceId: value == null),
    updateSession: false,
  );

  void setVoiceSpeed(double value) => updateSelectedJap(
    state.selectedJap.copyWith(voiceSpeed: value.clamp(0.2, 0.7)),
    updateSession: false,
  );

  void setVolume(double value) => updateSelectedJap(
    state.selectedJap.copyWith(volume: value.clamp(0, 1)),
    updateSession: false,
  );

  void setSpeakInterval(SpeakInterval value) => updateSelectedJap(
    state.selectedJap.copyWith(speakInterval: value),
    updateSession: false,
  );

  void setDefaultBeads(int value) {
    if (value <= 0) return;
    updateSelectedJap(
      state.selectedJap.copyWith(beadTarget: value.clamp(1, 10000)),
      updateSession: state.currentBead == 0,
    );
  }

  void selectMantra(MalaMantra mantra, {String? customName}) {
    final id = switch (mantra) {
      MalaMantra.ramNaam => 'ram_naam',
      MalaMantra.omNamahShivaya => 'om_namah_shivaya',
      MalaMantra.gayatri => 'gayatri',
      MalaMantra.hareKrishna => 'hare_krishna',
      MalaMantra.custom =>
        state.customJaps.isEmpty ? null : state.customJaps.first.id,
    };
    if (id != null) selectJap(id);
  }

  void selectJap(String id) {
    final jap = state.allJaps.firstWhere(
      (item) => item.id == id,
      orElse: () => JapDefinition.builtIns.first,
    );
    _startNewSession(jap);
  }

  void startFromHistory(JapDefinition jap) => _startNewSession(jap);

  void saveCustomJap(JapDefinition jap, {bool select = false}) {
    final safe = jap.copyWith(
      id: jap.id.isEmpty
          ? 'custom_${DateTime.now().microsecondsSinceEpoch}'
          : jap.id,
    );
    final items = [...state.customJaps];
    final index = items.indexWhere((item) => item.id == safe.id);
    if (index == -1) {
      items.add(safe);
    } else {
      items[index] = safe;
    }
    state = state.copyWith(customJaps: items, lastUpdatedAt: DateTime.now());
    if (state.selectedJapId == safe.id || select) {
      _startNewSession(safe);
    } else {
      persistNow();
    }
  }

  void deleteCustomJap(String id) {
    final items = state.customJaps.where((item) => item.id != id).toList();
    if (state.selectedJapId == id) {
      state = state.copyWith(customJaps: items);
      _startNewSession(JapDefinition.builtIns.first);
      return;
    }
    state = state.copyWith(customJaps: items, lastUpdatedAt: DateTime.now());
    persistNow();
  }

  void updateSelectedJap(JapDefinition jap, {required bool updateSession}) {
    final customs = [...state.customJaps];
    final index = customs.indexWhere((item) => item.id == jap.id);
    if (index != -1) customs[index] = jap;
    state = state.copyWith(
      customJaps: customs,
      selectedJapSnapshot: jap,
      beadTarget: updateSession ? jap.beadTarget : state.beadTarget,
      vibrationEnabled: jap.vibrationEnabled,
      selectedMantra: _legacyMantra(jap),
      customMantraName: jap.isCustom ? jap.name : state.customMantraName,
      lastUpdatedAt: DateTime.now(),
    );
    persistNow();
  }

  void _startNewSession(JapDefinition jap) {
    final now = DateTime.now();
    state = state.copyWith(
      currentBead: 0,
      beadTarget: jap.beadTarget,
      completedMalas: 0,
      totalJap: 0,
      activeDurationMs: 0,
      sessionStartedAt: now,
      resumedAt: now,
      lastUpdatedAt: now,
      isPaused: false,
      completionPending: false,
      selectedJapId: jap.id,
      selectedJapSnapshot: jap,
      selectedMantra: _legacyMantra(jap),
      customMantraName: jap.isCustom ? jap.name : state.customMantraName,
      vibrationEnabled: jap.vibrationEnabled,
    );
    persistNow();
  }

  MalaMantra _legacyMantra(JapDefinition jap) => switch (jap.id) {
    'ram_naam' => MalaMantra.ramNaam,
    'om_namah_shivaya' => MalaMantra.omNamahShivaya,
    'gayatri' => MalaMantra.gayatri,
    'hare_krishna' => MalaMantra.hareKrishna,
    _ => MalaMantra.custom,
  };

  void persistNow() {
    _preferences.setString(_storageKey, jsonEncode(state.toJson()));
  }

  MalaSessionState _restoreSession() {
    final raw =
        _preferences.getString(_storageKey) ??
        _preferences.getString(_legacyStorageKey);
    if (raw == null) return MalaSessionState.initial();
    try {
      return MalaSessionState.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return MalaSessionState.initial();
    }
  }
}

enum MalaMantra { ramNaam, omNamahShivaya, gayatri, hareKrishna, custom }

class MalaSessionState {
  const MalaSessionState({
    required this.currentBead,
    required this.beadTarget,
    required this.completedMalas,
    required this.totalJap,
    required this.activeDurationMs,
    required this.sessionStartedAt,
    required this.resumedAt,
    required this.lastUpdatedAt,
    required this.isPaused,
    required this.soundEnabled,
    required this.vibrationEnabled,
    required this.selectedMantra,
    required this.customMantraName,
    required this.completionPending,
    required this.customJaps,
    required this.selectedJapId,
    required this.selectedJapSnapshot,
  });

  factory MalaSessionState.initial() {
    final now = DateTime.now();
    final jap = JapDefinition.builtIns.first;
    return MalaSessionState(
      currentBead: 0,
      beadTarget: jap.beadTarget,
      completedMalas: 0,
      totalJap: 0,
      activeDurationMs: 0,
      sessionStartedAt: now,
      resumedAt: now,
      lastUpdatedAt: now,
      isPaused: false,
      soundEnabled: true,
      vibrationEnabled: jap.vibrationEnabled,
      selectedMantra: MalaMantra.ramNaam,
      customMantraName: 'Custom Jap',
      completionPending: false,
      customJaps: const [],
      selectedJapId: jap.id,
      selectedJapSnapshot: jap,
    );
  }

  factory MalaSessionState.fromJson(Map<String, Object?> json) {
    final target = (json['beadTarget'] as num?)?.toInt() ?? 108;
    final current = (json['currentBead'] as num?)?.toInt() ?? 0;
    if (target <= 0 || current < 0 || current > target) {
      return MalaSessionState.initial();
    }
    final customJaps = <JapDefinition>[];
    for (final item in json['customJaps'] as List<Object?>? ?? const []) {
      try {
        customJaps.add(
          JapDefinition.fromJson((item as Map).cast<String, Object?>()),
        );
      } on Object {
        // Ignore only the damaged item.
      }
    }
    final mantraName = json['selectedMantra'] as String? ?? '';
    JapDefinition snapshot;
    try {
      snapshot = JapDefinition.fromJson(
        (json['selectedJapSnapshot'] as Map).cast<String, Object?>(),
      );
    } on Object {
      final legacyId = switch (mantraName) {
        'omNamahShivaya' => 'om_namah_shivaya',
        'gayatri' => 'gayatri',
        'hareKrishna' => 'hare_krishna',
        _ => 'ram_naam',
      };
      snapshot = JapDefinition.builtIns.firstWhere(
        (item) => item.id == legacyId,
      );
    }
    final selectedId = json['selectedJapId'] as String? ?? snapshot.id;
    final selected = [
      ...JapDefinition.builtIns,
      ...customJaps,
    ].firstWhere((item) => item.id == selectedId, orElse: () => snapshot);
    return MalaSessionState(
      currentBead: current,
      beadTarget: target.clamp(1, 10000),
      completedMalas: ((json['completedMalas'] as num?)?.toInt() ?? 0).clamp(
        0,
        1000000,
      ),
      totalJap: ((json['totalJap'] as num?)?.toInt() ?? 0).clamp(0, 100000000),
      activeDurationMs: ((json['activeDurationMs'] as num?)?.toInt() ?? 0)
          .clamp(0, 100000000000),
      sessionStartedAt:
          DateTime.tryParse(json['sessionStartedAt'] as String? ?? '') ??
          DateTime.now(),
      resumedAt: DateTime.tryParse(json['resumedAt'] as String? ?? ''),
      lastUpdatedAt:
          DateTime.tryParse(json['lastUpdatedAt'] as String? ?? '') ??
          DateTime.now(),
      isPaused: json['isPaused'] as bool? ?? false,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      vibrationEnabled: selected.vibrationEnabled,
      selectedMantra: MalaMantra.values.firstWhere(
        (value) => value.name == mantraName,
        orElse: () =>
            selected.isCustom ? MalaMantra.custom : MalaMantra.ramNaam,
      ),
      customMantraName: selected.isCustom ? selected.name : 'Custom Jap',
      completionPending: json['completionPending'] as bool? ?? false,
      customJaps: customJaps,
      selectedJapId: selected.id,
      selectedJapSnapshot: selected,
    );
  }

  final int currentBead;
  final int beadTarget;
  final int completedMalas;
  final int totalJap;
  final int activeDurationMs;
  final DateTime sessionStartedAt;
  final DateTime? resumedAt;
  final DateTime lastUpdatedAt;
  final bool isPaused;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final MalaMantra selectedMantra;
  final String customMantraName;
  final bool completionPending;
  final List<JapDefinition> customJaps;
  final String selectedJapId;
  final JapDefinition selectedJapSnapshot;

  List<JapDefinition> get allJaps => [...JapDefinition.builtIns, ...customJaps];
  JapDefinition get selectedJap => selectedJapSnapshot;
  double get progress => currentBead / beadTarget;

  Duration activeDuration([DateTime? at]) {
    final base = Duration(milliseconds: activeDurationMs);
    if (isPaused || resumedAt == null) return base;
    return base + (at ?? DateTime.now()).difference(resumedAt!);
  }

  Map<String, Object?> toJson() => {
    'currentBead': currentBead,
    'beadTarget': beadTarget,
    'completedMalas': completedMalas,
    'totalJap': totalJap,
    'activeDurationMs': activeDurationMs,
    'sessionStartedAt': sessionStartedAt.toIso8601String(),
    'resumedAt': resumedAt?.toIso8601String(),
    'lastUpdatedAt': lastUpdatedAt.toIso8601String(),
    'isPaused': isPaused,
    'soundEnabled': soundEnabled,
    'completionPending': completionPending,
    'selectedMantra': selectedMantra.name,
    'customJaps': customJaps.map((item) => item.toJson()).toList(),
    'selectedJapId': selectedJapId,
    'selectedJapSnapshot': selectedJapSnapshot.toJson(),
  };

  MalaSessionState copyWith({
    int? currentBead,
    int? beadTarget,
    int? completedMalas,
    int? totalJap,
    int? activeDurationMs,
    DateTime? sessionStartedAt,
    DateTime? resumedAt,
    bool clearResumedAt = false,
    DateTime? lastUpdatedAt,
    bool? isPaused,
    bool? soundEnabled,
    bool? vibrationEnabled,
    MalaMantra? selectedMantra,
    String? customMantraName,
    bool? completionPending,
    List<JapDefinition>? customJaps,
    String? selectedJapId,
    JapDefinition? selectedJapSnapshot,
  }) => MalaSessionState(
    currentBead: currentBead ?? this.currentBead,
    beadTarget: beadTarget ?? this.beadTarget,
    completedMalas: completedMalas ?? this.completedMalas,
    totalJap: totalJap ?? this.totalJap,
    activeDurationMs: activeDurationMs ?? this.activeDurationMs,
    sessionStartedAt: sessionStartedAt ?? this.sessionStartedAt,
    resumedAt: clearResumedAt ? null : resumedAt ?? this.resumedAt,
    lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    isPaused: isPaused ?? this.isPaused,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    selectedMantra: selectedMantra ?? this.selectedMantra,
    customMantraName: customMantraName ?? this.customMantraName,
    completionPending: completionPending ?? this.completionPending,
    customJaps: customJaps ?? this.customJaps,
    selectedJapId: selectedJapId ?? this.selectedJapId,
    selectedJapSnapshot: selectedJapSnapshot ?? this.selectedJapSnapshot,
  );
}
