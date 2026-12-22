import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_providers.dart';
import '../widgets/mini_player.dart';
import 'home/home_screen.dart';
import 'library/library_hub_screen.dart';
import 'playlists/playlists_screen.dart';
import 'settings/settings_screen.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(navTabIndexProvider);
    final gradient = context.sonora.brandGradient;

    final pages = const [
      HomeScreen(),
      LibraryHubScreen(),
      PlaylistsScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentTab,
        children: pages,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SonoraMiniPlayer(),
          Container(
            decoration: BoxDecoration(
              color: context.sonora.surfaceColor,
              border: Border(
                top: BorderSide(color: context.sonora.borderColor, width: 0.8),
              ),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  backgroundColor: context.sonora.surfaceColor,
                  indicatorColor: gradient.first.withOpacity(0.18),
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? gradient.first
                          : context.sonora.textSecondary,
                    );
                  }),
                  iconTheme: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return IconThemeData(
                      size: 23,
                      color: selected
                          ? gradient.first
                          : context.sonora.textSecondary,
                    );
                  }),
                ),
                child: NavigationBar(
                  height: 64,
                  selectedIndex: currentTab,
                  onDestinationSelected: (idx) {
                    ref.read(navTabIndexProvider.notifier).state = idx;
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.library_music_outlined),
                      selectedIcon: Icon(Icons.library_music_rounded),
                      label: 'Library',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.queue_music_outlined),
                      selectedIcon: Icon(Icons.queue_music_rounded),
                      label: 'Playlists',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: 'Settings',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}