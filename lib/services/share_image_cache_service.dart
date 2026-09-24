import 'dart:io';

/// Removes only locally generated share-card files. Backups, APKs, story
/// artwork and unrelated temporary files are deliberately left alone.
class ShareImageCacheService {
  static Future<int> clearGeneratedImages(Directory directory) async {
    if (!await directory.exists()) return 0;
    var removed = 0;
    await for (final entity in directory.list()) {
      if (entity is! File ||
          !entity.uri.pathSegments.last.startsWith('thirtu_achievement_')) {
        continue;
      }
      await entity.delete();
      removed++;
    }
    return removed;
  }
}
