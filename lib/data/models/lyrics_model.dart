class LyricLine {
  final Duration? timestamp;
  final String text;

  const LyricLine({
    this.timestamp,
    required this.text,
  });
}

class LyricsModel {
  final int id;
  final int songId;
  final String content;
  final bool isSynced;
  final String source; // 'embedded' | 'manual'
  final int updatedAt;

  const LyricsModel({
    this.id = 0,
    required this.songId,
    required this.content,
    required this.isSynced,
    required this.source,
    required this.updatedAt,
  });

  factory LyricsModel.fromDb(Map<String, dynamic> map) {
    return LyricsModel(
      id: (map['id'] as num).toInt(),
      songId: (map['song_id'] as num).toInt(),
      content: map['content'] as String? ?? '',
      isSynced: ((map['is_synced'] as num?)?.toInt() ?? 0) == 1,
      source: map['source'] as String? ?? 'manual',
      updatedAt: (map['updated_at'] as num?)?.toInt() ?? 0,
    );
  }

  List<LyricLine> parseLines() => parseLyricsText(content);

  static bool detectSynced(String raw) {
    final lrcRegex = RegExp(r'\[\d{1,2}:\d{2}(?:\.\d{1,3})?\]');
    return lrcRegex.hasMatch(raw);
  }

  static List<LyricLine> parseLyricsText(String raw) {
    final lines = raw.split('\n');
    final lrcRegex = RegExp(r'^\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\](.*)$');
    final parsed = <LyricLine>[];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final match = lrcRegex.firstMatch(trimmed);
      if (match != null) {
        final mins = int.tryParse(match.group(1) ?? '0') ?? 0;
        final secs = int.tryParse(match.group(2) ?? '0') ?? 0;
        final msRaw = match.group(3) ?? '0';
        final ms = int.tryParse(msRaw.padRight(3, '0').substring(0, 3)) ?? 0;
        final text = (match.group(4) ?? '').trim();
        if (text.isNotEmpty) {
          parsed.add(
            LyricLine(
              timestamp: Duration(minutes: mins, seconds: secs, milliseconds: ms),
              text: text,
            ),
          );
        }
      } else if (!trimmed.startsWith('[ar:') &&
          !trimmed.startsWith('[ti:') &&
          !trimmed.startsWith('[al:')) {
        parsed.add(LyricLine(text: trimmed));
      }
    }

    return parsed;
  }
}