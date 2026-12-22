import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/equalizer_model.dart';
import '../data/models/lyrics_model.dart';
import '../data/models/song_model.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/settings_backup_repository.dart';
import '../services/native_audio_effects_service.dart';
import '../services/sonora_audio_handler.dart';
import 'app_providers.dart';

final currentSongProvider = StreamProvider<SongModel?>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.currentSongStream;
});

final isPlayingProvider = StreamProvider<bool>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.playingStream;
});

final positionProvider = StreamProvider<Duration>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.positionStream;
});

final durationProvider = StreamProvider<Duration?>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.durationStream;
});

final queueSongsProvider = StreamProvider<List<SongModel>>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.songsQueueStream;
});

final sleepTimerProvider = StreamProvider<SleepTimerState>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.sleepTimerStream;
});

// Lyrics Provider keyed by SongModel
final songLyricsProvider =
    FutureProvider.family<LyricsModel?, SongModel>((ref, song) async {
  return LibraryRepository.instance.getLyricsForSong(song);
});

// Equalizer State Management (backed by SQLite + Real Android AudioEffect DSP)
class EqualizerController extends StateNotifier<EqualizerSettingsModel?> {
  EqualizerController() : super(null) {
    load();
  }

  List<EqualizerSettingsModel> _presets = [];
  List<EqualizerSettingsModel> get presets => _presets;

  EqualizerCapabilities get capabilities =>
      NativeAudioEffectsService.instance.capabilities;

  Future<void> load() async {
    _presets =
        await SettingsBackupRepository.instance.getAllEqualizerPresets();
    var active = _presets.firstWhere(
      (e) => e.isActive,
      orElse: () => _presets.first,
    );
    // v1.0.2: equalizer used to seed OFF, so sliders looked dead and
    // bass/virtualizer had no effect. Turn it (and loudness) ON once for
    // existing installs; after that the user's own toggle choice rules.
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('eq_default_on_v102') ?? false)) {
      await prefs.setBool('eq_default_on_v102', true);
      if (!active.isEnabled || !active.loudnessEnabled) {
        active = active.copyWith(isEnabled: true, loudnessEnabled: true);
        await SettingsBackupRepository.instance
            .saveAndActivateEqualizer(active);
        _presets =
            await SettingsBackupRepository.instance.getAllEqualizerPresets();
      }
    }
    state = active;
    await NativeAudioEffectsService.instance.applyFullSettings(active);
  }

  Future<void> toggleEnabled(bool enabled) async {
    final current = state;
    if (current == null) return;
    final updated = current.copyWith(isEnabled: enabled);
    state = updated;
    await NativeAudioEffectsService.instance.applyFullSettings(updated);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> selectPreset(EqualizerSettingsModel preset) async {
    // Tapping a preset means "use it": always switch the equalizer on.
    final updated = preset.copyWith(isEnabled: true, isActive: true);
    state = updated;
    await NativeAudioEffectsService.instance.applyFullSettings(updated);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
    _presets =
        await SettingsBackupRepository.instance.getAllEqualizerPresets();
  }

  Future<void> setBandLevel(int bandIndex, int levelMb) async {
    final current = state;
    if (current == null) return;
    final bands = List<int>.from(current.bandLevelsMb);
    while (bands.length <= bandIndex) {
      bands.add(0);
    }
    bands[bandIndex] = levelMb;
    final updated = current.copyWith(
      bandLevelsMb: bands,
      isEnabled: true,
    );
    state = updated;
    await NativeAudioEffectsService.instance.setEnabled(true);
    await NativeAudioEffectsService.instance.setBandLevel(bandIndex, levelMb);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> setBassBoost(int strength) async {
    final current = state;
    if (current == null) return;
    final updated = current.copyWith(bassBoost: strength, isEnabled: true);
    state = updated;
    await NativeAudioEffectsService.instance.setEnabled(true);
    await NativeAudioEffectsService.instance
        .setBassBoost(strength, eqEnabled: true);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> setVirtualizer(int strength) async {
    final current = state;
    if (current == null) return;
    final updated = current.copyWith(virtualizer: strength, isEnabled: true);
    state = updated;
    await NativeAudioEffectsService.instance.setEnabled(true);
    await NativeAudioEffectsService.instance
        .setVirtualizer(strength, eqEnabled: true);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> setReverb(int reverbPreset) async {
    final current = state;
    if (current == null) return;
    final updated =
        current.copyWith(reverbPreset: reverbPreset, isEnabled: true);
    state = updated;
    await NativeAudioEffectsService.instance.setEnabled(true);
    await NativeAudioEffectsService.instance
        .setReverb(reverbPreset, eqEnabled: true);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> setLoudnessEnhancer(bool enabled, {int? gainMb}) async {
    final current = state;
    if (current == null) return;
    final updated = current.copyWith(
      loudnessEnabled: enabled,
      loudnessGainMb: gainMb ?? current.loudnessGainMb,
      isEnabled: true,
    );
    state = updated;
    await NativeAudioEffectsService.instance.setEnabled(true);
    await NativeAudioEffectsService.instance
        .setLoudnessEnhancer(enabled, updated.loudnessGainMb);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> resetCurrent() async {
    final current = state;
    if (current == null) return;
    final bandCount = current.bandLevelsMb.length;
    final updated = current.copyWith(
      bandLevelsMb: List<int>.filled(bandCount, 0),
      bassBoost: 0,
      virtualizer: 0,
      reverbPreset: 0,
      loudnessEnabled: false,
      isEnabled: true,
    );
    state = updated;
    await NativeAudioEffectsService.instance.applyFullSettings(updated);
    await SettingsBackupRepository.instance.saveAndActivateEqualizer(updated);
  }

  Future<void> saveAsCustomPreset(String name) async {
    final current = state;
    if (current == null || name.trim().isEmpty) return;
    final saved =
        await SettingsBackupRepository.instance.saveCustomEqualizerPreset(
      presetName: name,
      base: current,
    );
    _presets =
        await SettingsBackupRepository.instance.getAllEqualizerPresets();
    state = saved;
  }
}

final equalizerProvider =
    StateNotifierProvider<EqualizerController, EqualizerSettingsModel?>((ref) {
  return EqualizerController();
});