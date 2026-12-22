import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/equalizer_model.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/gradient_button.dart';

class EqualizerScreen extends ConsumerWidget {
  const EqualizerScreen({super.key});

  String _formatDb(int mb) {
    final db = mb / 100.0;
    final sign = db > 0 ? '+' : '';
    return '$sign${db.toStringAsFixed(0)} dB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eq = ref.watch(equalizerProvider);
    final controller = ref.read(equalizerProvider.notifier);
    final presets = controller.presets;
    final caps = controller.capabilities;
    final gradient = context.sonora.brandGradient;

    if (eq == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final bandCount = caps.numberOfBands;
    final minMb = caps.minLevelMb.toDouble();
    final maxMb = caps.maxLevelMb.toDouble();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Equalizer'),
        actions: [
          Switch(
            value: eq.isEnabled,
            onChanged: (v) => controller.toggleEnabled(v),
          ),
          IconButton(
            tooltip: 'Save Custom Preset',
            icon: const Icon(Icons.save_outlined),
            onPressed: () => _showSavePresetDialog(context, controller),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Preset Chips Row
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: presets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final preset = presets[i];
                final active = preset.presetName == eq.presetName;
                return GestureDetector(
                  onTap: () => controller.selectPreset(preset),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      gradient:
                          active ? LinearGradient(colors: gradient) : null,
                      color: active ? null : context.sonora.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: active
                          ? null
                          : Border.all(color: context.sonora.borderColor),
                    ),
                    child: Center(
                      child: Text(
                        preset.presetName,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : context.sonora.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          // Band Sliders Card (Real Hardware Android Equalizer Bands)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            decoration: BoxDecoration(
              color: context.sonora.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.sonora.borderColor),
            ),
            child: Column(
              children: [
                if (!caps.initialized)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Start playing a track to bind live DSP audio session.',
                      style: TextStyle(
                        color: gradient.last,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(bandCount, (bandIdx) {
                    final levelMb = bandIdx < eq.bandLevelsMb.length
                        ? eq.bandLevelsMb[bandIdx].toDouble().clamp(minMb, maxMb)
                        : 0.0;
                    final freqHz = bandIdx < caps.centerFreqsHz.length
                        ? caps.centerFreqsHz[bandIdx]
                        : 1000;

                    return Expanded(
                      child: Column(
                        children: [
                          Text(
                            _formatDb(levelMb.round()),
                            style: TextStyle(
                              color: gradient.last,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 195,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 6,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 8,
                                  ),
                                  activeTrackColor: gradient.first,
                                  thumbColor: gradient.last,
                                  inactiveTrackColor:
                                      context.sonora.borderColor,
                                ),
                                child: Slider(
                                  value: levelMb,
                                  min: minMb,
                                  max: maxMb,
                                  onChanged: (val) => controller.setBandLevel(
                                    bandIdx,
                                    val.round(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            EqualizerCapabilities.formatFrequency(freqHz),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Bass Boost & Virtualizer Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.sonora.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.sonora.borderColor),
            ),
            child: Column(
              children: [
                _EffectSliderRow(
                  icon: Icons.speaker_rounded,
                  title: 'Bass Boost',
                  valueText: '+${(eq.bassBoost / 100).round()} dB',
                  value: eq.bassBoost.toDouble(),
                  max: 1000,
                  onChanged: (v) => controller.setBassBoost(v.round()),
                ),
                const SizedBox(height: 10),
                _EffectSliderRow(
                  icon: Icons.surround_sound_rounded,
                  title: 'Virtualizer',
                  valueText: '${(eq.virtualizer / 10).round()}%',
                  value: eq.virtualizer.toDouble(),
                  max: 1000,
                  onChanged: (v) => controller.setVirtualizer(v.round()),
                ),
                const SizedBox(height: 14),
                Divider(color: context.sonora.borderColor),
                const SizedBox(height: 10),

                // Reverb Selector (all Android presets, wraps cleanly)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Reverb',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    (label: 'Off', code: 0),
                    (label: 'Small Room', code: 1),
                    (label: 'Medium Room', code: 2),
                    (label: 'Large Room', code: 3),
                    (label: 'Medium Hall', code: 4),
                    (label: 'Large Hall', code: 5),
                    (label: 'Plate', code: 6),
                  ].map((r) {
                    final selected = eq.reverbPreset == r.code;
                    return GestureDetector(
                      onTap: () => controller.setReverb(r.code),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? LinearGradient(colors: gradient)
                              : null,
                          color: selected
                              ? null
                              : context.sonora.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: selected
                              ? null
                              : Border.all(
                                  color: context.sonora.borderColor),
                        ),
                        child: Text(
                          r.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : context.sonora.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // Loudness Enhancer
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Loudness Enhancer'),
                  subtitle: const Text('Normalize & boost perceived volume'),
                  value: eq.loudnessEnabled,
                  onChanged: (v) => controller.setLoudnessEnhancer(v),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: BorderSide(color: context.sonora.borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () => controller.resetCurrent(),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SonoraGradientButton(
                  label: 'Save Preset',
                  height: 48,
                  onPressed: () => _showSavePresetDialog(context, controller),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showSavePresetDialog(
    BuildContext context,
    EqualizerController controller,
  ) async {
    final nameCtrl = TextEditingController(text: 'My Vibe');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Custom Preset'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Preset Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      await controller.saveAsCustomPreset(nameCtrl.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved preset "${nameCtrl.text.trim()}"')),
        );
      }
    }
  }
}

class _EffectSliderRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String valueText;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  const _EffectSliderRow({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: gradient.first),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            Text(
              valueText,
              style: TextStyle(
                color: gradient.last,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(0, max),
          min: 0,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}