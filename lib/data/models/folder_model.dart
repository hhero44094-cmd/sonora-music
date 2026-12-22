class FolderModel {
  final String folderPath;
  final String folderName;
  final int songCount;
  final int totalSizeBytes;
  final bool isExcluded;

  const FolderModel({
    required this.folderPath,
    required this.folderName,
    required this.songCount,
    required this.totalSizeBytes,
    this.isExcluded = false,
  });

  String get formattedSize {
    if (totalSizeBytes < 1024 * 1024) {
      return '${(totalSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    if (totalSizeBytes < 1024 * 1024 * 1024) {
      return '${(totalSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(totalSizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}