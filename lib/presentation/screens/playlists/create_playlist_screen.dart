import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/playlist_repository.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';

class CreatePlaylistScreen extends ConsumerStatefulWidget {
  final List<int>? initialSongIds;

  const CreatePlaylistScreen({super.key, this.initialSongIds});

  @override
  ConsumerState<CreatePlaylistScreen> createState() =>
      _CreatePlaylistScreenState();
}

class _CreatePlaylistScreenState extends ConsumerState<CreatePlaylistScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _searchController = TextEditingController();
  late final Set<int> _selectedSongIds;
  String? _coverPath;
  bool _shareable = false;
  bool _saving = false;
  String _songFilter = '';

  @override
  void initState() {
    super.initState();
    _selectedSongIds = {...?widget.initialSongIds};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    if (res != null && res.files.single.path != null) {
      setState(() => _coverPath = res.files.single.path);
    }
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a playlist name')),
      );
      return;
    }

    setState(() => _saving = true);
    await PlaylistRepository.instance.createPlaylist(
      name: name,
      description: _descController.text.trim(),
      coverPath: _coverPath,
      isPublicShare: _shareable,
      initialSongIds: _selectedSongIds.toList(),
    );
    ref.read(libraryControllerProvider).invalidateAll();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final allSongs = ref.watch(allSongsProvider).valueOrNull ?? [];
    final filteredSongs = allSongs
        .where(
          (s) =>
              s.title.toLowerCase().contains(_songFilter.toLowerCase()) ||
              s.artist.toLowerCase().contains(_songFilter.toLowerCase()),
        )
        .toList();
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(title: const Text('Create Playlist')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            // Cover Picker
            Center(
              child: GestureDetector(
                onTap: _pickCover,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: context.sonora.surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: gradient.first.withOpacity(0.5),
                      width: 1.5,
                    ),
                  ),
                  child: _coverPath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.file(
                            File(_coverPath!),
                            fit: BoxFit.cover,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              color: gradient.first,
                              size: 32,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Add Cover',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text('Playlist Name',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'My Road Trip'),
            ),
            const SizedBox(height: 14),

            Text('Description (optional)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(
                hintText: 'Songs for long drives and late nights.',
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Add Songs (${_selectedSongIds.length} selected)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _songFilter = v),
              decoration: const InputDecoration(
                hintText: 'Search songs to add...',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 10),

            SizedBox(
              height: 180,
              child: filteredSongs.isEmpty
                  ? const Center(child: Text('No matching songs'))
                  : ListView.builder(
                      itemCount: filteredSongs.length,
                      itemBuilder: (_, i) {
                        final song = filteredSongs[i];
                        final checked = _selectedSongIds.contains(song.id);
                        return CheckboxListTile(
                          value: checked,
                          activeColor: gradient.first,
                          contentPadding: EdgeInsets.zero,
                          secondary: SonoraArtwork(
                            artworkPath: song.artworkPath,
                            size: 40,
                          ),
                          title: Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onChanged: (_) {
                            setState(() {
                              if (checked) {
                                _selectedSongIds.remove(song.id);
                              } else {
                                _selectedSongIds.add(song.id);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include in JSON Backup Exports'),
              subtitle: const Text('Exportable offline playlist metadata'),
              value: _shareable,
              onChanged: (v) => setState(() => _shareable = v),
            ),
            const SizedBox(height: 18),

            SonoraGradientButton(
              label: 'Create Playlist',
              isLoading: _saving,
              onPressed: _create,
            ),
          ],
        ),
      ),
    );
  }
}