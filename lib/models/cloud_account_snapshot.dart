import 'dart:convert';

import '../app_info.dart';
import '../models/local_profile.dart';
import '../models/avatar_family.dart';
import '../services/backup_service.dart';
import '../services/profile_service.dart';

/// Cloud v1 reuses the validated backup whitelist for each local child.
class CloudAccountSnapshot {
  CloudAccountSnapshot._(this.activeProfileId, this.children);
  static const schemaVersion = 1;
  final String activeProfileId;
  final List<Map<String, dynamic>> children;

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'activeProfileId': activeProfileId,
    'children': children,
  };

  factory CloudAccountSnapshot.validate(Object? value) {
    if (value is! Map ||
        value.keys.toSet().difference({
          'schemaVersion',
          'activeProfileId',
          'children',
        }).isNotEmpty ||
        value['schemaVersion'] != schemaVersion ||
        value['children'] is! List) {
      throw const FormatException('Unsupported cloud snapshot');
    }
    final entries = value['children'] as List;
    if (entries.isEmpty || entries.length > ProfileService.maxProfiles) {
      throw const FormatException('Invalid children');
    }
    final ids = <String>{};
    final children = <Map<String, dynamic>>[];
    for (final entry in entries) {
      if (entry is! Map || entry.length != 2 || entry['profile'] is! Map) {
        throw const FormatException('Invalid child');
      }
      final profile = Map<String, dynamic>.from(entry['profile'] as Map);
      if (profile.keys.toSet().difference({
            'id',
            'name',
            'avatarId',
            'avatarMode',
            'createdAt',
          }).isNotEmpty ||
          profile.length != 5) {
        throw const FormatException('Invalid profile');
      }
      final id = profile['id'];
      if (id is! String ||
          !RegExp(r'^profile_[A-Za-z0-9_-]{1,80}$').hasMatch(id) ||
          !ids.add(id) ||
          profile['name'] is! String ||
          (profile['name'] as String).length > 80 ||
          !AvatarFamily.values.any(
            (family) => family.name == profile['avatarId'],
          ) ||
          !{'family', 'custom'}.contains(profile['avatarMode']) ||
          profile['createdAt'] is! String ||
          DateTime.tryParse(profile['createdAt']) == null) {
        throw const FormatException('Invalid profile');
      }
      final backup = BackupService.decodeAndValidate(
        jsonEncode(entry['backup']),
      );
      final safeBackup = backupEnvelope(
        {
          ...backup.progress,
          'lastCelebratedAvatarStage':
              backup.progress['lastCelebratedAvatarStage'] ?? 0,
        },
        backup.preferences,
        backup.theme,
        backup.language,
      );
      if (backup.progress['childName'] != profile['name'] ||
          backup.progress['avatarId'] != profile['avatarId'] ||
          backup.progress['avatarMode'] != profile['avatarMode']) {
        throw const FormatException('Inconsistent profile');
      }
      final child = {'profile': profile, 'backup': safeBackup};
      if (utf8.encode(jsonEncode(child)).length > 450 * 1024) {
        throw const FormatException('Child state too large');
      }
      children.add(child);
    }
    final active = value['activeProfileId'];
    if (active is! String || !ids.contains(active)) {
      throw const FormatException('Invalid active profile');
    }
    return CloudAccountSnapshot._(active, children);
  }

  static Map<String, dynamic> backupEnvelope(
    Map<String, dynamic> progress,
    Map<String, dynamic> preferences,
    Map<String, dynamic> theme,
    String language,
  ) => {
    'app': 'Balnadu',
    'backupVersion': BackupService.backupVersion,
    'appVersion': appVersion,
    'exportedAt': '2000-01-01T00:00:00.000',
    'data': {
      'progress': progress,
      'preferences': preferences,
      'theme': theme,
      'language': language,
    },
  };

  bool get hasMeaningfulData =>
      children.length > 1 ||
      children.any((child) {
        final profile = child['profile'] as Map;
        final progress =
            ((child['backup'] as Map)['data'] as Map)['progress'] as Map;
        return (profile['name'] as String).isNotEmpty ||
            profile['avatarId'] != 'cat' ||
            profile['avatarMode'] == 'custom' ||
            (progress['longestStreak'] as int) > 1 ||
            (progress['quizResults'] as List).isNotEmpty ||
            (progress['readerPositions'] as Map).isNotEmpty ||
            (progress['comicPositions'] as Map).isNotEmpty ||
            (progress['earnedBadges'] as List).isNotEmpty ||
            (progress['wordsLearned'] as List).isNotEmpty ||
            (progress['totalReadingSeconds'] as int) > 0 ||
            (progress['comicsCompleted'] as int) > 0 ||
            (progress['comicPagesTurned'] as int) > 0;
      });

  List<LocalProfile> get profiles => children
      .map(
        (child) => LocalProfile.fromJson({
          ...child['profile'] as Map<String, dynamic>,
          'avatarPhotoPath': '',
        }),
      )
      .toList();
}
