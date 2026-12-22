import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../data/models/equalizer_model.dart';
import '../data/models/song_model.dart';
import 'native_audio_effects_service.dart';

enum SonoraRepeatMode { off, all, one }

class SleepTimerState {
  final bool isActive;
  final bool stopAfterCurrentSong;
  final Duration totalDuration;
  final Duration remaining;
  final bool fadeOut;
  final String endAction; // 'pause' | 'stop'

  const SleepTimerState({
    this.isActive = false,
    this.stopAfterCurrentSong = false,
    this.totalDuration = Duration.zero,
    this.remaining = Duration.zero,
    this.fadeOut = true,
    this.endAction = 'pause',
  });

  SleepTimerState copyWith({
    bool? isActive,
    bool? stopAfterCurrentSong,
    Duration? totalDuration,
    Duration? remaining,
    bool? fadeOut,
    String? endAction,
  }) {
    return SleepTimerState(
      isActive: isActive ?? this.isActive,
      stopAfterCurrentSong: stopAfterCurrentSong ?? this.stopAfterCurrentSong,
      totalDuration: totalDuration ?? this.totalDuration,
      remaining: remaining ?? this.remaining,
      fadeOut: fadeOut ?? this.fadeOut,
      endAction: endAction ?? this.endAction,
    );
  }
}

class SonoraAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  final ConcatenatingAudioSource _playlistSource =
      ConcatenatingAudioSource(children: []);

  final List<SongModel> _songsQueue = [];
  final StreamController<List<SongModel>> _songsQueueController =
      StreamController<List<SongModel>>.broadcast();
  final StreamController<SongModel?> _currentSongController =
      StreamController<SongModel?>.broadcast();
  final StreamController<SleepTimerState> _sleepTimerController =
      StreamController<SleepTimerState>.broadcast();
  final StreamController<void> _statsUpdatedController =
      StreamController<void>.broadcast();

  SongModel? _currentSong;
  int _currentIndex = -1;
  bool _shuffleEnabled = false;
  SonoraRepeatMode _repeatMode = SonoraRepeatMode.off;
  double _playbackSpeed = 1.0;

  // Tracking listened time for accurate local statistics
  int? _activeTrackedSongId;
  String _activeTrackedGenre = 'Unknown';
  DateTime? _trackSegmentStartedAt;
  int _accumulatedListenedMs = 0;
  bool _countedPlayForCurrentTrack = false;

  // Sleep timer
  SleepTimerState _sleepTimerState = const SleepTimerState();
  Timer? _sleepTickTimer;
  Timer? _sessionSaveTimer;
  bool _wasPlayingBeforeInterruption = false;

  // Streams
  Stream<List<SongModel>> get songsQueueStream => _songsQueueController.stream;
  Stream<SongModel?> get currentSongStream => _currentSongController.stream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get playingStream => _player.playingStream;
  Stream<SleepTimerState> get sleepTimerStream => _sleepTimerController.stream;
  Stream<void> get statsUpdatedStream => _statsUpdatedController.stream;

  List<SongModel> get currentSongsQueue => List.unmodifiable(_songsQueue);
  SongModel? get currentSong => _currentSong;
  int get currentIndex => _currentIndex;
  bool get isPlaying => _player.playing;
  bool get shuffleEnabled => _shuffleEnabled;
  SonoraRepeatMode get repeatMode => _repeatMode;
  double get playbackSpeed => _playbackSpeed;
  Duration get currentPosition => _player.position;
  SleepTimerState get sleepTimerState => _sleepTimerState;
  int? get audioSessionId => _player.androidAudioSessionId;

  static const MethodChannel _notificationChannel =
      MethodChannel('com.fj.sonora_music/playback_notification');

  SonoraAudioHandler() {
    // Register player -> notification propagation synchronously, before any
    // async session setup, so the very first play always broadcasts state.
    _player.playbackEventStream.listen(_broadcastPlaybackState);
    _player.playingStream.listen((playing) {
      if (playing) {
        _trackSegmentStartedAt ??= DateTime.now();
      } else {
        _flushSegmentListeningTime();
      }
      _broadcastPlaybackState(_player.playbackEvent);
      _updateFallbackNotification();
      _saveSessionState();
    });
    _notificationChannel.setMethodCallHandler((call) async {
      if (call.method == 'action') {
        switch (call.arguments as String?) {
          case 'previous':
            await skipToPrevious();
            break;
          case 'play_pause':
            if (_player.playing) {
              await pause();
            } else {
              await play();
            }
            break;
          case 'next':
            await skipToNext();
            break;
        }
      }
    });
    _broadcastPlaybackState(_player.playbackEvent);
    _init();
  }

  /// Guaranteed visible playback notification, posted natively with the
  /// same notification id (1124) and channel audio_service uses, so the
  /// two can never duplicate: whichever posts last simply replaces it.
  Future<void> _updateFallbackNotification() async {
    final song = _currentSong;
    try {
      if (song == null) {
        await _notificationChannel.invokeMethod('cancel');
        return;
      }
      await _notificationChannel.invokeMethod('show', {
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'playing': _player.playing,
        'artworkPath':
            _validArtUri(song.artworkPath) != null ? song.artworkPath : null,
      });
    } catch (_) {
      // Notification is best-effort; playback must never break over it.
    }
  }

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    // Handle audio interruptions (calls, alarms, navigation prompts)
    session.interruptionEventStream.listen((event) {
      if (event.begin) {
        switch (event.type) {
          case AudioInterruptionType.duck:
            _player.setVolume(0.35);
            break;
          case AudioInterruptionType.pause:
          case AudioInterruptionType.unknown:
            _wasPlayingBeforeInterruption = _player.playing;
            if (_wasPlayingBeforeInterruption) pause();
            break;
        }
      } else {
        switch (event.type) {
          case AudioInterruptionType.duck:
            _player.setVolume(1.0);
            break;
          case AudioInterruptionType.pause:
            if (_wasPlayingBeforeInterruption) {
              _wasPlayingBeforeInterruption = false;
              play();
            }
            break;
          case AudioInterruptionType.unknown:
            _wasPlayingBeforeInterruption = false;
            break;
        }
      }
    });

    // Pause when headphones / Bluetooth audio device disconnects
    session.becomingNoisyEventStream.listen((_) {
      if (_player.playing) {
        pause();
      }
    });

    // Bind real Android AudioEffects whenever ExoPlayer assigns audioSessionId
    _player.androidAudioSessionIdStream.listen((sessionId) async {
      if (sessionId != null && sessionId > 0) {
        await NativeAudioEffectsService.instance.initEffects(sessionId);
        await _applySavedEqualizerSettings();
      }
    });

    // Track changes
    _player.currentIndexStream.listen((index) async {
      if (index == null || index < 0 || index >= _songsQueue.length) return;

      // Flush stats for previous song before switching
      await _commitSongListeningStats(completed: false);

      // Sleep timer "End of Song" check
      if (_sleepTimerState.isActive &&
          _sleepTimerState.stopAfterCurrentSong &&
          _currentIndex != -1 &&
          index != _currentIndex) {
        _triggerSleepTimerCompletion();
        return;
      }

      _currentIndex = index;
      final song = _songsQueue[index];
      _currentSong = song;
      _currentSongController.add(song);

      _activeTrackedSongId = song.id;
      _activeTrackedGenre = song.genre;
      _accumulatedListenedMs = 0;
      _countedPlayForCurrentTrack = false;
      _trackSegmentStartedAt = _player.playing ? DateTime.now() : null;

      mediaItem.add(_songToMediaItem(song));
      _broadcastPlaybackState(_player.playbackEvent);
      _updateFallbackNotification();
      _saveSessionState();
    });

    // Handle track completion
    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed) {
        await _commitSongListeningStats(completed: true);
        if (_sleepTimerState.isActive &&
            _sleepTimerState.stopAfterCurrentSong) {
          _triggerSleepTimerCompletion();
        }
      }
    });

    // Periodic session save every 10 seconds while playing
    _sessionSaveTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_player.playing) {
        _saveSessionState();
      }
    });
  }

  Future<void> _applySavedEqualizerSettings() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'equalizer_settings',
        where: 'is_active = 1',
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final eq = EqualizerSettingsModel.fromDb(rows.first);
        await NativeAudioEffectsService.instance.applyFullSettings(eq);
      }
    } catch (e) {
      debugPrint('Failed to apply saved EQ: $e');
    }
  }

  Uri? _validArtUri(String? path) {
    if (path == null || path.isEmpty) return null;
    try {
      // A missing/invalid art file can make the Android notification
      // builder fail silently; only hand over art that really exists.
      if (File(path).existsSync()) return Uri.file(path);
    } catch (_) {}
    return null;
  }

  MediaItem _songToMediaItem(SongModel song) {
    return MediaItem(
      id: song.id.toString(),
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: song.duration,
      artUri: _validArtUri(song.artworkPath),
      extras: {
        'songId': song.id,
        'filePath': song.filePath,
        'genre': song.genre,
      },
    );
  }

  AudioSource _songToAudioSource(SongModel song) {
    final uri = song.contentUri.isNotEmpty
        ? Uri.parse(song.contentUri)
        : Uri.file(song.filePath);
    return AudioSource.uri(uri, tag: _songToMediaItem(song));
  }

  void _broadcastPlaybackState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState]!,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _currentIndex >= 0 ? _currentIndex : 0,
      ),
    );
  }

  // ===========================================================================
  // QUEUE & PLAYBACK CONTROLS
  // ===========================================================================

  Future<void> setQueueAndPlay(
    List<SongModel> songs, {
    int initialIndex = 0,
    bool autoPlay = true,
    Duration? initialPosition,
  }) async {
    if (songs.isEmpty) return;

    await _commitSongListeningStats(completed: false);

    final safeIndex = initialIndex.clamp(0, songs.length - 1);
    _songsQueue
      ..clear()
      ..addAll(songs);
    _songsQueueController.add(List.unmodifiable(_songsQueue));

    final mediaItems = songs.map(_songToMediaItem).toList();
    queue.add(mediaItems);

    await _playlistSource.clear();
    await _playlistSource.addAll(songs.map(_songToAudioSource).toList());

    _currentIndex = safeIndex;
    _currentSong = songs[safeIndex];
    _currentSongController.add(_currentSong);
    mediaItem.add(mediaItems[safeIndex]);

    _activeTrackedSongId = _currentSong!.id;
    _activeTrackedGenre = _currentSong!.genre;
    _accumulatedListenedMs = 0;
    _countedPlayForCurrentTrack = false;

    await _player.setAudioSource(
      _playlistSource,
      initialIndex: safeIndex,
      initialPosition: initialPosition ?? Duration.zero,
    );
    await _player.setSpeed(_playbackSpeed);
    await _player.setVolume(1.0);

    if (autoPlay) {
      await play();
    } else {
      _broadcastPlaybackState(_player.playbackEvent);
    }
    _saveSessionState();
  }

  Future<void> playNext(SongModel song) async {
    if (_songsQueue.isEmpty) {
      await setQueueAndPlay([song]);
      return;
    }
    final insertIndex = (_currentIndex + 1).clamp(0, _songsQueue.length);
    _songsQueue.insert(insertIndex, song);
    _songsQueueController.add(List.unmodifiable(_songsQueue));
    queue.add(_songsQueue.map(_songToMediaItem).toList());
    await _playlistSource.insert(insertIndex, _songToAudioSource(song));
    _saveSessionState();
  }

  Future<void> addToQueue(SongModel song) async {
    if (_songsQueue.isEmpty) {
      await setQueueAndPlay([song]);
      return;
    }
    _songsQueue.add(song);
    _songsQueueController.add(List.unmodifiable(_songsQueue));
    queue.add(_songsQueue.map(_songToMediaItem).toList());
    await _playlistSource.add(_songToAudioSource(song));
    _saveSessionState();
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _songsQueue.length) return;
    if (_songsQueue.length == 1) {
      await clearQueue();
      return;
    }
    _songsQueue.removeAt(index);
    await _playlistSource.removeAt(index);

    if (index < _currentIndex) {
      _currentIndex--;
    } else if (index == _currentIndex) {
      _currentIndex = _currentIndex.clamp(0, _songsQueue.length - 1);
      _currentSong = _songsQueue[_currentIndex];
      _currentSongController.add(_currentSong);
      mediaItem.add(_songToMediaItem(_currentSong!));
    }

    _songsQueueController.add(List.unmodifiable(_songsQueue));
    queue.add(_songsQueue.map(_songToMediaItem).toList());
    _saveSessionState();
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _songsQueue.length ||
        newIndex < 0 ||
        newIndex > _songsQueue.length) {
      return;
    }
    var target = newIndex;
    if (oldIndex < target) target -= 1;
    if (oldIndex == target) return;

    final moved = _songsQueue.removeAt(oldIndex);
    _songsQueue.insert(target, moved);
    await _playlistSource.move(oldIndex, target);

    if (_currentIndex == oldIndex) {
      _currentIndex = target;
    } else if (oldIndex < _currentIndex && target >= _currentIndex) {
      _currentIndex--;
    } else if (oldIndex > _currentIndex && target <= _currentIndex) {
      _currentIndex++;
    }

    _songsQueueController.add(List.unmodifiable(_songsQueue));
    queue.add(_songsQueue.map(_songToMediaItem).toList());
    _saveSessionState();
  }

  Future<void> clearQueue() async {
    await _commitSongListeningStats(completed: false);
    await _player.stop();
    await _playlistSource.clear();
    _songsQueue.clear();
    _currentIndex = -1;
    _currentSong = null;
    _songsQueueController.add(const []);
    _currentSongController.add(null);
    queue.add(const []);
    _updateFallbackNotification();
    _saveSessionState();
  }

  Future<void> skipToIndex(int index) async {
    if (index < 0 || index >= _songsQueue.length) return;
    await _player.seek(Duration.zero, index: index);
    if (!_player.playing) await play();
  }

  Future<void> toggleShuffle() async {
    _shuffleEnabled = !_shuffleEnabled;
    await _player.setShuffleModeEnabled(_shuffleEnabled);
  }

  Future<void> setShuffle(bool enabled) async {
    _shuffleEnabled = enabled;
    await _player.setShuffleModeEnabled(enabled);
  }

  Future<void> cycleRepeatMode() async {
    switch (_repeatMode) {
      case SonoraRepeatMode.off:
        _repeatMode = SonoraRepeatMode.all;
        await _player.setLoopMode(LoopMode.all);
        break;
      case SonoraRepeatMode.all:
        _repeatMode = SonoraRepeatMode.one;
        await _player.setLoopMode(LoopMode.one);
        break;
      case SonoraRepeatMode.one:
        _repeatMode = SonoraRepeatMode.off;
        await _player.setLoopMode(LoopMode.off);
        break;
    }
  }

  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed.clamp(0.5, 2.0);
    await _player.setSpeed(_playbackSpeed);
  }

  void updateSongInQueue(SongModel updatedSong) {
    var changed = false;
    for (var i = 0; i < _songsQueue.length; i++) {
      if (_songsQueue[i].id == updatedSong.id) {
        _songsQueue[i] = updatedSong;
        changed = true;
      }
    }
    if (_currentSong?.id == updatedSong.id) {
      _currentSong = updatedSong;
      _currentSongController.add(updatedSong);
      mediaItem.add(_songToMediaItem(updatedSong));
    }
    if (changed) {
      _songsQueueController.add(List.unmodifiable(_songsQueue));
      queue.add(_songsQueue.map(_songToMediaItem).toList());
    }
  }

  // BaseAudioHandler overrides
  @override
  Future<void> play() async {
    final session = await AudioSession.instance;
    if (await session.setActive(true)) {
      await _player.setVolume(1.0);
      await _player.play();
      // Make sure native EQ/bass/virtualizer/reverb/loudness are bound to
      // the live audio session and saved settings are applied, even if
      // the session-id stream event was missed.
      unawaited(_ensureEffectsBound());
    }
  }

  Future<void> _ensureEffectsBound() async {
    final sessionId = _player.androidAudioSessionId;
    if (sessionId != null && sessionId > 0) {
      await NativeAudioEffectsService.instance.initEffects(sessionId);
      await _applySavedEqualizerSettings();
    }
  }

  @override
  Future<void> pause() async {
    await _player.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    if (_songsQueue.isEmpty) return;
    if (_player.hasNext) {
      await _player.seekToNext();
      if (!_player.playing) await play();
    } else if (_repeatMode == SonoraRepeatMode.all) {
      await _player.seek(Duration.zero, index: 0);
      if (!_player.playing) await play();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_songsQueue.isEmpty) return;
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
      if (!_player.playing) await play();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) => skipToIndex(index);

  @override
  Future<void> stop() async {
    await _commitSongListeningStats(completed: false);
    await _player.stop();
    try {
      await _notificationChannel.invokeMethod('cancel');
    } catch (_) {}
    await super.stop();
  }

  // ===========================================================================
  // SLEEP TIMER
  // ===========================================================================

  void startSleepTimer({
    required Duration duration,
    bool stopAfterCurrentSong = false,
    bool fadeOut = true,
    String endAction = 'pause',
  }) {
    _sleepTickTimer?.cancel();

    if (stopAfterCurrentSong) {
      _sleepTimerState = SleepTimerState(
        isActive: true,
        stopAfterCurrentSong: true,
        totalDuration: _currentSong?.duration ?? Duration.zero,
        remaining: _currentSong?.duration ?? Duration.zero,
        fadeOut: fadeOut,
        endAction: endAction,
      );
      _sleepTimerController.add(_sleepTimerState);
      return;
    }

    _sleepTimerState = SleepTimerState(
      isActive: true,
      stopAfterCurrentSong: false,
      totalDuration: duration,
      remaining: duration,
      fadeOut: fadeOut,
      endAction: endAction,
    );
    _sleepTimerController.add(_sleepTimerState);

    _sleepTickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final nextRemaining =
          _sleepTimerState.remaining - const Duration(seconds: 1);
      if (nextRemaining <= Duration.zero) {
        _triggerSleepTimerCompletion();
        return;
      }

      // Smooth fade-out during final 12 seconds if enabled
      if (_sleepTimerState.fadeOut && nextRemaining.inSeconds <= 12) {
        final vol = (nextRemaining.inSeconds / 12.0).clamp(0.08, 1.0);
        _player.setVolume(vol);
      }

      _sleepTimerState = _sleepTimerState.copyWith(remaining: nextRemaining);
      _sleepTimerController.add(_sleepTimerState);
    });
  }

  void updateSleepTimerOptions({bool? fadeOut, String? endAction}) {
    _sleepTimerState = _sleepTimerState.copyWith(
      fadeOut: fadeOut,
      endAction: endAction,
    );
    _sleepTimerController.add(_sleepTimerState);
  }

  void cancelSleepTimer() {
    _sleepTickTimer?.cancel();
    _sleepTickTimer = null;
    _player.setVolume(1.0);
    _sleepTimerState = const SleepTimerState();
    _sleepTimerController.add(_sleepTimerState);
  }

  Future<void> _triggerSleepTimerCompletion() async {
    final action = _sleepTimerState.endAction;
    cancelSleepTimer();
    if (action == 'stop') {
      await stop();
    } else {
      await pause();
    }
    await _player.setVolume(1.0);
  }

  // ===========================================================================
  // SESSION PERSISTENCE & LISTENING STATISTICS
  // ===========================================================================

  Future<void> _saveSessionState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_currentSong != null) {
        await prefs.setInt(AppConstants.prefLastSongId, _currentSong!.id);
        await prefs.setInt(
          AppConstants.prefLastPositionMs,
          _player.position.inMilliseconds,
        );
        await prefs.setInt(AppConstants.prefLastQueueIndex, _currentIndex);
        await prefs.setStringList(
          AppConstants.prefLastQueueIds,
          _songsQueue.map((s) => s.id.toString()).toList(),
        );
      }
    } catch (_) {}
  }

  Future<void> restoreLastSession(List<SongModel> allSongs) async {
    if (_songsQueue.isNotEmpty || allSongs.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final idsRaw = prefs.getStringList(AppConstants.prefLastQueueIds);
      final lastPosMs = prefs.getInt(AppConstants.prefLastPositionMs) ?? 0;
      final lastIdx = prefs.getInt(AppConstants.prefLastQueueIndex) ?? 0;

      if (idsRaw == null || idsRaw.isEmpty) return;

      final songMap = {for (final s in allSongs) s.id: s};
      final restored = <SongModel>[];
      for (final idStr in idsRaw) {
        final id = int.tryParse(idStr);
        if (id != null && songMap.containsKey(id)) {
          restored.add(songMap[id]!);
        }
      }

      if (restored.isNotEmpty) {
        await setQueueAndPlay(
          restored,
          initialIndex: lastIdx.clamp(0, restored.length - 1),
          autoPlay: false,
          initialPosition: Duration(milliseconds: lastPosMs),
        );
      }
    } catch (_) {}
  }

  void _flushSegmentListeningTime() {
    if (_trackSegmentStartedAt != null) {
      final elapsed =
          DateTime.now().difference(_trackSegmentStartedAt!).inMilliseconds;
      if (elapsed > 0) {
        _accumulatedListenedMs += elapsed;
      }
      _trackSegmentStartedAt = null;
    }
  }

  Future<void> _commitSongListeningStats({required bool completed}) async {
    _flushSegmentListeningTime();
    final songId = _activeTrackedSongId;
    final listenedMs = _accumulatedListenedMs;
    _accumulatedListenedMs = 0;

    if (songId == null || listenedMs < 3000) return;

    try {
      final db = await DatabaseHelper.instance.database;
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final shouldIncrementPlayCount =
          !_countedPlayForCurrentTrack && (completed || listenedMs >= 15000);
      if (shouldIncrementPlayCount) {
        _countedPlayForCurrentTrack = true;
      }

      await db.transaction((txn) async {
        if (shouldIncrementPlayCount) {
          await txn.rawUpdate(
            'UPDATE songs SET play_count = play_count + 1, last_played_at = ? WHERE id = ?',
            [nowMs, songId],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE songs SET last_played_at = ? WHERE id = ?',
            [nowMs, songId],
          );
        }

        await txn.insert('playback_history', {
          'song_id': songId,
          'played_at': nowMs,
          'duration_listened_ms': listenedMs,
          'completed': completed ? 1 : 0,
        });

        final existingStat = await txn.query(
          'listening_statistics',
          where: 'stat_date = ?',
          whereArgs: [dateStr],
          limit: 1,
        );

        if (existingStat.isEmpty) {
          await txn.insert('listening_statistics', {
            'stat_date': dateStr,
            'total_duration_ms': listenedMs,
            'songs_played_count': shouldIncrementPlayCount ? 1 : 0,
            'top_genre': _activeTrackedGenre,
          });
        } else {
          await txn.rawUpdate(
            '''
            UPDATE listening_statistics
            SET total_duration_ms = total_duration_ms + ?,
                songs_played_count = songs_played_count + ?,
                top_genre = ?
            WHERE stat_date = ?
            ''',
            [
              listenedMs,
              shouldIncrementPlayCount ? 1 : 0,
              _activeTrackedGenre,
              dateStr,
            ],
          );
        }
      });

      _statsUpdatedController.add(null);
    } catch (e) {
      debugPrint('Stats commit error: $e');
    }
  }

  Future<void> disposeHandler() async {
    _sleepTickTimer?.cancel();
    _sessionSaveTimer?.cancel();
    await _songsQueueController.close();
    await _currentSongController.close();
    await _sleepTimerController.close();
    await _statsUpdatedController.close();
    await _player.dispose();
  }
}