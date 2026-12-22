import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/gradient_button.dart';

class ThemesScreen extends ConsumerStatefulWidget {
  const ThemesScreen({super.key});

  @override
  ConsumerState<ThemesScreen> createState() => _ThemesScreenState();
}

class _ThemesScreenState extends ConsumerState<ThemesScreen> {
  late SonoraThemePreset _preset;
  late SonoraAccentOption _accent;
  late bool _darkMode;
  late bool _albumArtBlur;

  @override
  void initState() {
    super.initState();
    final current = ref.read(appSettingsProvider);
    _preset = current.themePreset;
    _accent = current.accentOption;
    _darkMode = current.darkMode;
    _albumArtBlur = current.albumArtBlur;
  }

  static const _presetMeta = [
    (
      preset: SonoraThemePreset.amoledBlack,
      name: 'AMOLED Black',
      colors: [Color(0xFF050508), Color(0xFF1F1638)],
    ),
    (
      preset: SonoraThemePreset.midnightPurple,
      name: 'Midnight Purple',
      colors: [Color(0xFF120826), Color(0xFF4C1D95)],
    ),
    (
      preset: SonoraThemePreset.oceanBlue,
      name: 'Ocean Blue',
      colors: [Color(0xFF061026), Color(0xFF1D4ED8)],
    ),
    (
      preset: SonoraThemePreset.sunset,
      name: 'Sunset',
      colors: [Color(0xFF1F0B10), Color(0xFFC2410C)],
    ),
    (
      preset: SonoraThemePreset.forest,
      name: 'Forest',
      colors: [Color(0xFF071A12), Color(0xFF047857)],
    ),
    (
      preset: SonoraThemePreset.graphite,
      name: 'Graphite',
      colors: [Color(0xFF13141A), Color(0xFF374151)],
    ),
  ];

  Future<void> _apply() async {
    await ref.read(appSettingsProvider.notifier).setTheme(
          preset: _preset,
          accent: _accent,
          darkMode: _darkMode,
          albumArtBlur: _albumArtBlur,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Theme saved and applied')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeGrad = SonoraColors.accentGradient(_accent);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Themes'),
        actions: [
          IconButton(
            tooltip: 'Reset Default',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() {
                _preset = SonoraThemePreset.amoledBlack;
                _accent = SonoraAccentOption.purpleBlue;
                _darkMode = true;
                _albumArtBlur = true;
              });
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          children: [
            Text(
              'Theme Presets',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _presetMeta.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (_, i) {
                final item = _presetMeta[i];
                final selected = _preset == item.preset;
                return GestureDetector(
                  onTap: () => setState(() => _preset = item.preset),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              colors: item.colors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: selected
                                  ? activeGrad.first
                                  : context.sonora.borderColor,
                              width: selected ? 2.4 : 1,
                            ),
                          ),
                          child: selected
                              ? Align(
                                  alignment: Alignment.topRight,
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: CircleAvatar(
                                      radius: 10,
                                      backgroundColor: activeGrad.first,
                                      child: const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 22),
            Text(
              'Accent Colour',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: SonoraAccentOption.values.map((opt) {
                final grad = SonoraColors.accentGradient(opt);
                final selected = _accent == opt;
                return GestureDetector(
                  onTap: () => setState(() => _accent = opt),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: grad),
                      border: selected
                          ? Border.all(color: Colors.white, width: 2.5)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 22)
                        : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: context.sonora.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.sonora.borderColor),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(Icons.dark_mode_outlined,
                        color: activeGrad.first),
                    title: const Text('Dark Mode'),
                    subtitle: const Text('AMOLED optimized'),
                    value: _darkMode,
                    onChanged: (v) => setState(() => _darkMode = v),
                  ),
                  Divider(color: context.sonora.borderColor, height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(Icons.blur_on_rounded,
                        color: activeGrad.first),
                    title: const Text('Album Art Blur'),
                    subtitle: const Text('Soften player backgrounds'),
                    value: _albumArtBlur,
                    onChanged: (v) => setState(() => _albumArtBlur = v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),
            SonoraGradientButton(
              label: 'Apply Theme',
              onPressed: _apply,
            ),
          ],
        ),
      ),
    );
  }
}