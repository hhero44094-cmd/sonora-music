import 'dart:convert';

class EqualizerCapabilities {
  final bool initialized;
  final int sessionId;
  final int numberOfBands;
  final int minLevelMb;
  final int maxLevelMb;
  final List<int> centerFreqsHz;
  final bool bassBoostSupported;
  final bool virtualizerSupported;
  final bool reverbSupported;
  final bool loudnessSupported;

  const EqualizerCapabilities({
    this.initialized = false,
    this.sessionId = 0,
    this.numberOfBands = 5,
    this.minLevelMb = -1500,
    this.maxLevelMb = 1500,
    this.centerFreqsHz = const [60, 230, 910, 3600, 14000],
    this.bassBoostSupported = true,
    this.virtualizerSupported = true,
    this.reverbSupported = true,
    this.loudnessSupported = true,
  });

  factory EqualizerCapabilities.fromMap(Map<dynamic, dynamic> map) {
    final freqsRaw = map['centerFreqsHz'] as List<dynamic>?;
    return EqualizerCapabilities(
      initialized: map['initialized'] == true,
      sessionId: (map['sessionId'] as num?)?.toInt() ?? 0,
      numberOfBands: (map['numberOfBands'] as num?)?.toInt() ?? 5,
      minLevelMb: (map['minLevelMb'] as num?)?.toInt() ?? -1500,
      maxLevelMb: (map['maxLevelMb'] as num?)?.toInt() ?? 1500,
      centerFreqsHz: freqsRaw?.map((e) => (e as num).toInt()).toList() ??
          const [60, 230, 910, 3600, 14000],
      bassBoostSupported: map['bassBoostSupported'] == true,
      virtualizerSupported: map['virtualizerSupported'] == true,
      reverbSupported: map['reverbSupported'] == true,
      loudnessSupported: map['loudnessSupported'] == true,
    );
  }

  static String formatFrequency(int hz) {
    if (hz >= 1000) {
      final khz = hz / 1000;
      return khz == khz.roundToDouble()
          ? '${khz.toInt()}kHz'
          : '${khz.toStringAsFixed(1)}kHz';
    }
    return '${hz}Hz';
  }
}

class EqualizerSettingsModel {
  final int id;
  final String presetName;
  final bool isEnabled;
  final List<int> bandLevelsMb;
  final int bassBoost; // 0..1000
  final int virtualizer; // 0..1000
  final int reverbPreset; // 0=Off, 1..6 Android PresetReverb
  final bool loudnessEnabled;
  final int loudnessGainMb; // 0..2000
  final bool isCustom;
  final bool isActive;
  final int updatedAt;

  const EqualizerSettingsModel({
    required this.id,
    required this.presetName,
    required this.isEnabled,
    required this.bandLevelsMb,
    required this.bassBoost,
    required this.virtualizer,
    required this.reverbPreset,
    required this.loudnessEnabled,
    required this.loudnessGainMb,
    required this.isCustom,
    required this.isActive,
    required this.updatedAt,
  });

  factory EqualizerSettingsModel.fromDb(Map<String, dynamic> map) {
    final bandsRaw =
        jsonDecode(map['band_levels_json'] as String? ?? '[0,0,0,0,0]')
            as List<dynamic>;
    return EqualizerSettingsModel(
      id: (map['id'] as num).toInt(),
      presetName: map['preset_name'] as String? ?? 'Flat',
      isEnabled: ((map['is_enabled'] as num?)?.toInt() ?? 0) == 1,
      bandLevelsMb: bandsRaw.map((e) => (e as num).toInt()).toList(),
      bassBoost: (map['bass_boost'] as num?)?.toInt() ?? 0,
      virtualizer: (map['virtualizer'] as num?)?.toInt() ?? 0,
      reverbPreset: (map['reverb_preset'] as num?)?.toInt() ?? 0,
      loudnessEnabled: ((map['loudness_enabled'] as num?)?.toInt() ?? 0) == 1,
      loudnessGainMb: (map['loudness_gain_mb'] as num?)?.toInt() ?? 500,
      isCustom: ((map['is_custom'] as num?)?.toInt() ?? 0) == 1,
      isActive: ((map['is_active'] as num?)?.toInt() ?? 0) == 1,
      updatedAt: (map['updated_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'preset_name': presetName,
      'is_enabled': isEnabled ? 1 : 0,
      'band_levels_json': jsonEncode(bandLevelsMb),
      'bass_boost': bassBoost,
      'virtualizer': virtualizer,
      'reverb_preset': reverbPreset,
      'loudness_enabled': loudnessEnabled ? 1 : 0,
      'loudness_gain_mb': loudnessGainMb,
      'is_custom': isCustom ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'updated_at': updatedAt,
    };
  }

  EqualizerSettingsModel copyWith({
    int? id,
    String? presetName,
    bool? isEnabled,
    List<int>? bandLevelsMb,
    int? bassBoost,
    int? virtualizer,
    int? reverbPreset,
    bool? loudnessEnabled,
    int? loudnessGainMb,
    bool? isCustom,
    bool? isActive,
    int? updatedAt,
  }) {
    return EqualizerSettingsModel(
      id: id ?? this.id,
      presetName: presetName ?? this.presetName,
      isEnabled: isEnabled ?? this.isEnabled,
      bandLevelsMb: bandLevelsMb ?? this.bandLevelsMb,
      bassBoost: bassBoost ?? this.bassBoost,
      virtualizer: virtualizer ?? this.virtualizer,
      reverbPreset: reverbPreset ?? this.reverbPreset,
      loudnessEnabled: loudnessEnabled ?? this.loudnessEnabled,
      loudnessGainMb: loudnessGainMb ?? this.loudnessGainMb,
      isCustom: isCustom ?? this.isCustom,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}