import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';

class SongInfoScreen extends ConsumerStatefulWidget {
  final SongModel song;

  const SongInfoScreen({super.key, required this.song});

  @override
  ConsumerState<SongInfoScreen> createState() => _SongInfoScreenState();
}

class _SongInfoScreenState extends ConsumerState<SongInfoScreen> {
  late SongModel _song;
  late TextEditingController _titleCtrl;
  late TextEditingController _artistCtrl;
  late TextEditingController _albumCtrl;
  late TextEditingController _genreCtrl;
  late TextEditingController _yearCtrl;
  late TextEditingController _trackCtrl;
  late TextEditingController _discCtrl;
  String? _newArtworkPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _song = widget.song;
    _titleCtrl = TextEditingController(text: _song.title);
    _artistCtrl = TextEditingController(text: _song.artist);
    _albumCtrl = TextEditingController(text: _song.album);
    _genreCtrl = TextEditingController(text: _song.genre);
    _yearCtrl = TextEditingController(
      text: _song.year > 0 ? _song.year.toString() : '',
    );
    _trackCtrl = TextEditingController(
      text: _song.trackNumber > 0 ? _song.trackNumber.toString() : '1',
    );
    _discCtrl = TextEditingController(text: _song.discNumber.toString());
    _loadTechnicalDetails();
  }

  Future<void> _loadTechnicalDetails() async {
    final enriched = await LibraryRepository.instance.refreshTechnicalInfo(_song);
    if (mounted) {
      setState(() {
        _song = enriched;
        if (_genreCtrl.text == 'Unknown' && enriched.genre != 'Unknown') {
          _genreCtrl.text = enriched.genre;
        }
        if (_yearCtrl.text.isEmpty && enriched.year > 0) {
          _yearCtrl.text = enriched.year.toString();
        }
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _albumCtrl.dispose();
    _genreCtrl.dispose();
    _yearCtrl.dispose();
    _trackCtrl.dispose();
    _discCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickArtwork() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    if (res != null && res.files.single.path != null) {
      setState(() => _newArtworkPath = res.files.single.path);
    }
  }

  Future<void> _saveChanges() async {
    setState(() => _saving = true);
    final res = await LibraryRepository.instance.updateSongMetadata(
      song: _song,
      title: _titleCtrl.text.trim().isEmpty
          ? _song.title
          : _titleCtrl.text.trim(),
      artist: _artistCtrl.text.trim().isEmpty
          ? _song.artist
          : _artistCtrl.text.trim(),
      album: _albumCtrl.text.trim().isEmpty
          ? _song.album
          : _albumCtrl.text.trim(),
      genre: _genreCtrl.text.trim().isEmpty
          ? 'Unknown'
          : _genreCtrl.text.trim(),
      year: int.tryParse(_yearCtrl.text.trim()) ?? _song.year,
      trackNumber: int.tryParse(_trackCtrl.text.trim()) ?? _song.trackNumber,
      discNumber: int.tryParse(_discCtrl.text.trim()) ?? _song.discNumber,
      artworkPath: _newArtworkPath,
    );

    if (res.success && res.updatedSong != null) {
      _song = res.updatedSong!;
      ref.read(audioHandlerProvider).updateSongInQueue(_song);
      ref.read(libraryControllerProvider).invalidateAll();
    }

    setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message)),
      );
      if (res.success) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    final art = _newArtworkPath ?? _song.artworkPath;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Song Information'),
        actions: [
          IconButton(
            tooltip: 'Share Audio File',
            icon: const Icon(Icons.share_rounded),
            onPressed: () => Share.shareXFiles(
              [XFile(_song.filePath)],
              text: '${_song.title} - ${_song.artist}',
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Center(
              child: Column(
                children: [
                  SonoraArtwork(
                    artworkPath: art,
                    size: 132,
                    borderRadius: 20,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _pickArtwork,
                    icon: Icon(
                      Icons.image_outlined,
                      size: 18,
                      color: gradient.first,
                    ),
                    label: const Text('Edit Cover'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _field('Song Title', _titleCtrl),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(child: _field('Artist', _artistCtrl)),
                const SizedBox(width: 12),
                Expanded(child: _field('Album', _albumCtrl)),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(child: _field('Genre', _genreCtrl)),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    'Year',
                    _yearCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _field(
                    'Track Number',
                    _trackCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    'Disc',
                    _discCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Technical File Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.sonora.surfaceColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.sonora.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'File Details',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _detailRow(
                    context,
                    Icons.audio_file_outlined,
                    'Format',
                    _song.bitrate > 0
                        ? '${_song.format} • ${_song.bitrate} kbps'
                        : _song.format,
                  ),
                  _detailRow(
                    context,
                    Icons.graphic_eq_rounded,
                    'Sample Rate',
                    '${_song.sampleRate} Hz',
                  ),
                  _detailRow(
                    context,
                    Icons.sd_storage_outlined,
                    'Size',
                    _song.formattedSize,
                  ),
                  _detailRow(
                    context,
                    Icons.timer_outlined,
                    'Duration',
                    _song.formattedDuration,
                  ),
                  _detailRow(
                    context,
                    Icons.folder_open_rounded,
                    'Location',
                    _song.filePath,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            SonoraGradientButton(
              label: 'Save Changes',
              isLoading: _saving,
              onPressed: _saveChanges,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl, {
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.sonora.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboardType,
        ),
      ],
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: context.sonora.textSecondary),
          const SizedBox(width: 8),
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}