import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/album_model.dart';
import '../data/models/artist_model.dart';
import '../data/models/folder_model.dart';
import '../data/models/genre_model.dart';
import '../data/models/playlist_model.dart';
import '../data/models/song_model.dart';
import '../data/models/stats_model.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/playlist_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../services/native_media_service.dart';
import 'app_providers.dart';

final songSortProvider =
    StateProvider<SongSortOption>((ref) => SongSortOption.dateAdded);

final libraryRefreshTickProvider = StateProvider<int>((ref) => 0);

final isScanningProvider = StateProvider<bool>((ref) => false);

class LibraryController {
  final Ref _ref;
  LibraryController(this._ref);

  Future<int> rescanLibrary({bool restoreSessionIfEmpty = false}) async {
    _ref.read(isScanningProvider.notifier).state = true;
    try {
      final count = await LibraryRepository.instance.syncDeviceLibrary();
      _ref.read(libraryRefreshTickProvider.notifier).state++;
      if (restoreSessionIfEmpty) {
        final settings = _ref.read(appSettingsProvider);
        if (settings.resumeOnStartup) {
          final songs = await LibraryRepository.instance.getAllSongs();
          await _ref.read(audioHandlerProvider).restoreLastSession(songs);
        }
      }
      return count;
    } finally {
      _ref.read(isScanningProvider.notifier).state = false;
    }
  }

  Future<bool> toggleFavorite(int songId) async {
    final isFav = await LibraryRepository.instance.toggleFavorite(songId);
    _ref.read(libraryRefreshTickProvider.notifier).state++;
    final handler = _ref.read(audioHandlerProvider);
    final current = handler.currentSong;
    if (current != null && current.id == songId) {
      handler.updateSongInQueue(current.copyWith(isFavorite: isFav));
    }
    return isFav;
  }

  void invalidateAll() {
    _ref.read(libraryRefreshTickProvider.notifier).state++;
  }
}

final libraryControllerProvider = Provider<LibraryController>((ref) {
  return LibraryController(ref);
});

final allSongsProvider = FutureProvider<List<SongModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  final sort = ref.watch(songSortProvider);
  return LibraryRepository.instance.getAllSongs(sort: sort);
});

final recentlyPlayedProvider = FutureProvider<List<SongModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getRecentlyPlayed();
});

final recentlyAddedProvider = FutureProvider<List<SongModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getRecentlyAdded();
});

final mostPlayedProvider = FutureProvider<List<SongModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getMostPlayed();
});

final favoriteSongsProvider = FutureProvider<List<SongModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getFavoriteSongs();
});

final allAlbumsProvider = FutureProvider<List<AlbumModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getAllAlbums();
});

final allArtistsProvider = FutureProvider<List<ArtistModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getAllArtists();
});

final allGenresProvider = FutureProvider<List<GenreModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getAllGenres();
});

final allFoldersProvider = FutureProvider<List<FolderModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getAllFolders();
});

final storageStatsProvider = FutureProvider<DeviceStorageStats>((ref) async {
  return NativeMediaService.instance.getStorageStats();
});

final playlistsProvider = FutureProvider<List<PlaylistModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return PlaylistRepository.instance.getAllPlaylists();
});

final playlistSongsProvider =
    FutureProvider.family<List<SongModel>, int>((ref, playlistId) async {
  ref.watch(libraryRefreshTickProvider);
  return PlaylistRepository.instance.getPlaylistSongs(playlistId);
});

final listeningStatsProvider =
    FutureProvider<ListeningStatsSummary>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return StatsRepository.instance.getListeningStatsSummary();
});

// Search
final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<SongModel>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  final query = ref.watch(searchQueryProvider);
  return LibraryRepository.instance.searchSongs(query);
});

final searchHistoryProvider = FutureProvider<List<String>>((ref) async {
  ref.watch(libraryRefreshTickProvider);
  return LibraryRepository.instance.getSearchHistory();
});