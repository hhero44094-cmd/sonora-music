import 'package:flutter/services.dart';
import '../core/constants/app_constants.dart';
import '../data/models/equalizer_model.dart';

class NativeAudioEffectsService {
  NativeAudioEffectsService._();
  static final NativeAudioEffectsService instance =
      NativeAudioEffectsService._();

  static const MethodChannel _channel =
      MethodChannel(AppConstants.effectsChannel);

  EqualizerCapabilities _capabilities = const EqualizerCapabilities();
  EqualizerCapabilities get capabilities => _capabilities;

  Future<EqualizerCapabilities> initEffects(int sessionId) async {
    if (sessionId <= 0) return _capabilities;
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'initEffects',
      {'sessionId': sessionId},
    );
    if (raw != null) {
      _capabilities = EqualizerCapabilities.fromMap(raw);
    }
    return _capabilities;
  }

  Future<void> setEnabled(bool enabled) async {
    await _channel.invokeMethod('setEnabled', {'enabled': enabled});
  }

  Future<void> setBandLevel(int band, int levelMb) async {
    await _channel.invokeMethod('setBandLevel', {
      'band': band,
      'levelMb': levelMb,
    });
  }

  Future<void> setAllBandLevels(List<int> levelsMb) async {
    await _channel.invokeMethod('setAllBandLevels', {
      'levelsMb': levelsMb,
    });
  }

  Future<void> setBassBoost(int strength, {required bool eqEnabled}) async {
    await _channel.invokeMethod('setBassBoost', {
      'strength': strength,
      'eqEnabled': eqEnabled,
    });
  }

  Future<void> setVirtualizer(int strength, {required bool eqEnabled}) async {
    await _channel.invokeMethod('setVirtualizer', {
      'strength': strength,
      'eqEnabled': eqEnabled,
    });
  }

  Future<void> setReverb(int preset, {required bool eqEnabled}) async {
    await _channel.invokeMethod('setReverb', {
      'preset': preset,
      'eqEnabled': eqEnabled,
    });
  }

  Future<void> setLoudnessEnhancer(bool enabled, int gainMb) async {
    await _channel.invokeMethod('setLoudnessEnhancer', {
      'enabled': enabled,
      'gainMb': gainMb,
    });
  }

  Future<void> applyFullSettings(EqualizerSettingsModel settings) async {
    await setEnabled(settings.isEnabled);
    await setAllBandLevels(settings.bandLevelsMb);
    await setBassBoost(settings.bassBoost, eqEnabled: settings.isEnabled);
    await setVirtualizer(settings.virtualizer, eqEnabled: settings.isEnabled);
    await setReverb(settings.reverbPreset, eqEnabled: settings.isEnabled);
    await setLoudnessEnhancer(
      settings.isEnabled && settings.loudnessEnabled,
      settings.loudnessGainMb,
    );
  }

  Future<void> releaseEffects() async {
    await _channel.invokeMethod('releaseEffects');
  }
}