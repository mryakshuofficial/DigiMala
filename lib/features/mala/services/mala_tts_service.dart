import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../domain/jap_models.dart';

final malaTtsServiceProvider = Provider<MalaTtsService>((ref) {
  final service = MalaTtsService();
  ref.onDispose(service.dispose);
  return service;
});

class TtsVoiceOption {
  const TtsVoiceOption({required this.name, required this.locale});
  final String name;
  final String locale;
}

class MalaTtsService {
  MalaTtsService() {
    _tts.awaitSpeakCompletion(false);
    _availability = _loadAvailability();
  }

  final FlutterTts _tts = FlutterTts();
  late final Future<void> _availability;
  final Set<String> _languages = {};
  final List<TtsVoiceOption> _voices = [];
  bool _disposed = false;

  Future<List<TtsVoiceOption>> voicesFor(VoiceLanguage language) async {
    await _availability;
    return _voices
        .where((voice) => _sameLanguage(voice.locale, language.locale))
        .toList(growable: false);
  }

  Future<bool> speakLatest(JapDefinition jap) async {
    if (_disposed || !jap.voiceEnabled || jap.mantraText.trim().isEmpty) {
      return true;
    }
    try {
      await _availability;
      final locale = _bestLocale(jap.voiceLanguage.locale);
      if (locale == null) return false;
      await _tts.stop();
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(jap.voiceSpeed.clamp(0.2, 0.7));
      await _tts.setVolume(jap.volume.clamp(0, 1));
      if (jap.voiceId != null && jap.voiceId!.isNotEmpty) {
        final matching = _voices.where(
          (voice) =>
              voice.name == jap.voiceId && _sameLanguage(voice.locale, locale),
        );
        if (matching.isNotEmpty) {
          await _tts.setVoice({
            'name': matching.first.name,
            'locale': matching.first.locale,
          });
        }
      }
      await _tts.speak(jap.mantraText);
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } on Object {
      // TTS must never interrupt counting or lifecycle transitions.
    }
  }

  Future<void> _loadAvailability() async {
    try {
      final languages = await _tts.getLanguages;
      if (languages is List) {
        _languages.addAll(languages.map((item) => item.toString()));
      }
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (final item in voices) {
          if (item is Map) {
            final name = item['name']?.toString() ?? '';
            final locale = item['locale']?.toString() ?? '';
            if (name.isNotEmpty && locale.isNotEmpty) {
              _voices.add(TtsVoiceOption(name: name, locale: locale));
            }
          }
        }
      }
    } on Object {
      _languages.clear();
      _voices.clear();
    }
  }

  String? _bestLocale(String preferred) {
    if (_languages.any(
      (item) => item.toLowerCase() == preferred.toLowerCase(),
    )) {
      return preferred;
    }
    final language = preferred.split(RegExp('[-_]')).first.toLowerCase();
    for (final available in _languages) {
      if (available.toLowerCase().startsWith(language)) return available;
    }
    return null;
  }

  bool _sameLanguage(String left, String right) =>
      left.split(RegExp('[-_]')).first.toLowerCase() ==
      right.split(RegExp('[-_]')).first.toLowerCase();

  Future<void> dispose() async {
    _disposed = true;
    await stop();
  }
}
