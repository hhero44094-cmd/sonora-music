import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, AppConstants.dbName);

    return openDatabase(
      fullPath,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. songs (cached MediaStore metadata index - no audio files duplicated)
    await db.execute('''
      CREATE TABLE songs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        media_store_id INTEGER UNIQUE NOT NULL,
        content_uri TEXT NOT NULL,
        file_path TEXT UNIQUE NOT NULL,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        artist_id INTEGER NOT NULL DEFAULT 0,
        album TEXT NOT NULL,
        album_id INTEGER NOT NULL DEFAULT 0,
        genre TEXT NOT NULL DEFAULT 'Unknown',
        duration_ms INTEGER NOT NULL DEFAULT 0,
        file_size INTEGER NOT NULL DEFAULT 0,
        mime_type TEXT NOT NULL DEFAULT 'audio/mpeg',
        format TEXT NOT NULL DEFAULT 'MP3',
        bitrate INTEGER NOT NULL DEFAULT 0,
        sample_rate INTEGER NOT NULL DEFAULT 44100,
        year INTEGER NOT NULL DEFAULT 0,
        track_number INTEGER NOT NULL DEFAULT 0,
        disc_number INTEGER NOT NULL DEFAULT 1,
        artwork_path TEXT,
        date_added INTEGER NOT NULL DEFAULT 0,
        folder_path TEXT NOT NULL DEFAULT '',
        folder_name TEXT NOT NULL DEFAULT '',
        play_count INTEGER NOT NULL DEFAULT 0,
        last_played_at INTEGER NOT NULL DEFAULT 0,
        is_available INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // 2. albums
    await db.execute('''
      CREATE TABLE albums (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        artist_id INTEGER NOT NULL DEFAULT 0,
        artwork_path TEXT,
        year INTEGER NOT NULL DEFAULT 0,
        song_count INTEGER NOT NULL DEFAULT 0,
        total_duration_ms INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // 3. artists
    await db.execute('''
      CREATE TABLE artists (
        id INTEGER PRIMARY KEY,
        name TEXT UNIQUE NOT NULL,
        artwork_path TEXT,
        album_count INTEGER NOT NULL DEFAULT 0,
        song_count INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // 4. genres
    await db.execute('''
      CREATE TABLE genres (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE NOT NULL,
        song_count INTEGER NOT NULL DEFAULT 0,
        artwork_path TEXT
      )
    ''');

    // 5. playlists
    await db.execute('''
      CREATE TABLE playlists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT DEFAULT '',
        cover_path TEXT,
        is_public_share INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // 6. playlist_songs
    await db.execute('''
      CREATE TABLE playlist_songs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        playlist_id INTEGER NOT NULL,
        song_id INTEGER NOT NULL,
        position INTEGER NOT NULL DEFAULT 0,
        added_at INTEGER NOT NULL,
        FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE,
        FOREIGN KEY (song_id) REFERENCES songs(id) ON DELETE CASCADE
      )
    ''');

    // 7. playback_history
    await db.execute('''
      CREATE TABLE playback_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id INTEGER NOT NULL,
        played_at INTEGER NOT NULL,
        duration_listened_ms INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (song_id) REFERENCES songs(id) ON DELETE CASCADE
      )
    ''');

    // 8. favorites
    await db.execute('''
      CREATE TABLE favorites (
        song_id INTEGER PRIMARY KEY,
        added_at INTEGER NOT NULL,
        FOREIGN KEY (song_id) REFERENCES songs(id) ON DELETE CASCADE
      )
    ''');

    // 9. lyrics
    await db.execute('''
      CREATE TABLE lyrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id INTEGER UNIQUE NOT NULL,
        content TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        source TEXT NOT NULL DEFAULT 'manual',
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (song_id) REFERENCES songs(id) ON DELETE CASCADE
      )
    ''');

    // 10. equalizer_settings
    await db.execute('''
      CREATE TABLE equalizer_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        preset_name TEXT UNIQUE NOT NULL,
        is_enabled INTEGER NOT NULL DEFAULT 0,
        band_levels_json TEXT NOT NULL,
        bass_boost INTEGER NOT NULL DEFAULT 0,
        virtualizer INTEGER NOT NULL DEFAULT 0,
        reverb_preset INTEGER NOT NULL DEFAULT 0,
        loudness_enabled INTEGER NOT NULL DEFAULT 0,
        loudness_gain_mb INTEGER NOT NULL DEFAULT 0,
        is_custom INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      )
    ''');

    // 11. app_settings
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    // 12. listening_statistics
    await db.execute('''
      CREATE TABLE listening_statistics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        stat_date TEXT UNIQUE NOT NULL,
        total_duration_ms INTEGER NOT NULL DEFAULT 0,
        songs_played_count INTEGER NOT NULL DEFAULT 0,
        top_genre TEXT DEFAULT 'Unknown'
      )
    ''');

    // Auxiliary operational tables (Search History, Excluded Folders, Backup History)
    await db.execute('''
      CREATE TABLE search_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        query TEXT UNIQUE NOT NULL,
        searched_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE excluded_folders (
        folder_path TEXT PRIMARY KEY,
        added_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE backup_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        file_name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        file_size INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    // Performance Indexes
    await db.execute('CREATE INDEX idx_songs_title ON songs(title)');
    await db.execute('CREATE INDEX idx_songs_artist ON songs(artist)');
    await db.execute('CREATE INDEX idx_songs_album_id ON songs(album_id)');
    await db.execute('CREATE INDEX idx_songs_genre ON songs(genre)');
    await db.execute('CREATE INDEX idx_songs_folder ON songs(folder_path)');
    await db.execute('CREATE INDEX idx_songs_date_added ON songs(date_added DESC)');
    await db.execute('CREATE INDEX idx_songs_play_count ON songs(play_count DESC)');
    await db.execute('CREATE INDEX idx_history_played_at ON playback_history(played_at DESC)');
    await db.execute('CREATE INDEX idx_playlist_songs_pid ON playlist_songs(playlist_id, position)');

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Seed built-in Equalizer presets (values in millibels: -1500..1500 for 5 bands)
    final presets = <Map<String, dynamic>>[
      {
        'preset_name': 'Flat',
        'bands': [0, 0, 0, 0, 0],
        'bass': 0,
        'virt': 0,
        'reverb': 0,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Pop',
        'bands': [200, 100, -100, 200, 300],
        'bass': 250,
        'virt': 200,
        'reverb': 0,
        'custom': 0,
        'active': 1,
      },
      {
        'preset_name': 'Rock',
        'bands': [450, 250, -150, 300, 450],
        'bass': 400,
        'virt': 250,
        'reverb': 2,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Jazz',
        'bands': [300, 150, 100, 250, 350],
        'bass': 200,
        'virt': 350,
        'reverb': 1,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Classical',
        'bands': [350, 200, -100, 250, 400],
        'bass': 100,
        'virt': 400,
        'reverb': 4,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Dance',
        'bands': [550, 350, 50, 200, 450],
        'bass': 600,
        'virt': 300,
        'reverb': 0,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Hip-Hop',
        'bands': [600, 400, 0, 150, 300],
        'bass': 700,
        'virt': 200,
        'reverb': 0,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Electronic',
        'bands': [500, 300, 100, 350, 500],
        'bass': 550,
        'virt': 450,
        'reverb': 2,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Acoustic',
        'bands': [250, 200, 150, 300, 200],
        'bass': 150,
        'virt': 250,
        'reverb': 1,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'Bass',
        'bands': [700, 500, 100, 0, 0],
        'bass': 800,
        'virt': 150,
        'reverb': 0,
        'custom': 0,
        'active': 0,
      },
      {
        'preset_name': 'My Vibe',
        'bands': [300, 100, 100, 200, 400],
        'bass': 500,
        'virt': 400,
        'reverb': 1,
        'custom': 1,
        'active': 0,
      },
    ];

    for (final preset in presets) {
      await db.insert('equalizer_settings', {
        'preset_name': preset['preset_name'],
        'is_enabled': preset['active'] == 1 ? 1 : 0,
        'band_levels_json': jsonEncode(preset['bands']),
        'bass_boost': preset['bass'],
        'virtualizer': preset['virt'],
        'reverb_preset': preset['reverb'],
        'loudness_enabled': preset['active'] == 1 ? 1 : 0,
        'loudness_gain_mb': 500,
        'is_custom': preset['custom'],
        'is_active': preset['active'],
        'updated_at': now,
      });
    }

    // Default App Settings
    final defaultSettings = <String, String>{
      'theme_preset': 'amoledBlack',
      'accent_option': 'purpleBlue',
      'dark_mode': 'true',
      'album_art_blur': 'true',
      'resume_on_startup': 'true',
      'gapless_playback': 'true',
      'crossfade_seconds': '0',
      'playback_speed': '1.0',
      'auto_scan_on_launch': 'true',
      'notifications_enabled': 'true',
      'language': 'English',
      'default_play_mode': 'normal',
    };

    for (final entry in defaultSettings.entries) {
      await db.insert('app_settings', {
        'key': entry.key,
        'value': entry.value,
        'updated_at': now,
      });
    }
  }
}