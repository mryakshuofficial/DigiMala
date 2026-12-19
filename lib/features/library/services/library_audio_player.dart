import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Playback state for the Spiritual Library's single audio slot.
///
/// Deliberately separate from [MalaTtsService]: that service speaks the
/// mantra once per bead during a jap session, while this one plays a longer
/// recorded track (aarti, bhajan, discourse) the member chose to listen to.
/// The two never share a player.
class LibraryAudioState {
  const LibraryAudioState({
    this.playingContentId,
    this.isPlaying = false,
    this.isLoading = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.error = false,
  });

  final String? playingContentId;
  final bool isPlaying;
  final bool isLoading;
  final Duration position;
  final Duration duration;

  /// Set when the file was missing or failed to load, so the UI can show a
  /// short message instead of a silently stuck player.
  final bool error;

  double get progress => duration.inMilliseconds <= 0
      ? 0
      : (position.inMilliseconds / duration.inMilliseconds).clamp(0, 1);

  bool isActiveFor(String contentId) => playingContentId == contentId;

  LibraryAudioState copyWith({
    String? playingContentId,
    bool clearPlayingContentId = false,
    bool? isPlaying,
    bool? isLoading,
    Duration? position,
    Duration? duration,
    bool? error,
  }) => LibraryAudioState(
    playingContentId: clearPlayingContentId
        ? null
        : playingContentId ?? this.playingContentId,
    isPlaying: isPlaying ?? this.isPlaying,
    isLoading: isLoading ?? this.isLoading,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    error: error ?? false,
  );
}

final libraryAudioPlayerProvider =
    NotifierProvider<LibraryAudioPlayerController, LibraryAudioState>(
      LibraryAudioPlayerController.new,
    );

class LibraryAudioPlayerController extends Notifier<LibraryAudioState> {
  late final AudioPlayer _player;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;

  @override
  LibraryAudioState build() {
    _player = AudioPlayer();
    _positionSub = _player.onPositionChanged.listen((position) {
      state = state.copyWith(position: position);
    });
    _durationSub = _player.onDurationChanged.listen((duration) {
      state = state.copyWith(duration: duration);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      state = state.copyWith(isPlaying: false, position: state.duration);
    });
    ref.onDispose(() {
      _positionSub?.cancel();
      _durationSub?.cancel();
      _completeSub?.cancel();
      _player.dispose();
    });
    return const LibraryAudioState();
  }

  /// Plays [audioPath] for [contentId]. Any other library audio currently
  /// playing is stopped first, cleanly, before this one starts. Never
  /// autoplays on its own — only ever called from a user tap.
  Future<void> play(String contentId, String audioPath) async {
    if (state.isActiveFor(contentId) && state.isPlaying) return;
    if (state.playingContentId != null && !state.isActiveFor(contentId)) {
      await _player.stop();
    }
    final file = File(audioPath);
    if (!file.existsSync()) {
      state = LibraryAudioState(playingContentId: contentId, error: true);
      return;
    }
    state = LibraryAudioState(playingContentId: contentId, isLoading: true);
    try {
      await _player.play(DeviceFileSource(audioPath));
      state = state.copyWith(isLoading: false, isPlaying: true);
    } on Object {
      state = LibraryAudioState(playingContentId: contentId, error: true);
    }
  }

  Future<void> pause() async {
    if (!state.isPlaying) return;
    await _player.pause();
    state = state.copyWith(isPlaying: false);
  }

  Future<void> resume() async {
    if (state.playingContentId == null || state.isPlaying) return;
    await _player.resume();
    state = state.copyWith(isPlaying: true);
  }

  Future<void> seek(Duration position) async {
    if (state.playingContentId == null) return;
    await _player.seek(position);
    state = state.copyWith(position: position);
  }

  Future<void> stop() async {
    if (state.playingContentId == null) return;
    await _player.stop();
    state = const LibraryAudioState();
  }

  /// Best-effort duration probe for a picked file, used by the Add Content
  /// form to store a duration without requiring playback first.
  Future<Duration?> probeDuration(String audioPath) async {
    final probe = AudioPlayer();
    try {
      await probe.setSourceDeviceFile(audioPath);
      final duration = await probe.getDuration();
      return duration;
    } on Object {
      return null;
    } finally {
      await probe.dispose();
    }
  }
}
