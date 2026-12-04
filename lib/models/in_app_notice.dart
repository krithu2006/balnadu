enum NoticeKind {
  badge,
  story,
  comic,
  quizStory,
  quizComic,
  avatar,
  newStory;

  bool get unique => this != story && this != comic;
}

typedef NoticeScope = ({String? accountId, String profileId});

class InAppNotice {
  const InAppNotice({
    required this.id,
    required this.kind,
    required this.subject,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final NoticeKind kind;
  final String subject;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get unread => readAt == null;

  static final _subjectPattern = RegExp(r'^[a-z][a-z0-9_]{0,79}$');
  static final _occurrencePattern = RegExp(r'^[0-9a-f]{32}$');

  static bool validSubject(String subject) => _subjectPattern.hasMatch(subject);

  static InAppNotice? decode(Object? raw) {
    if (raw case {
      'id': final String id,
      'kind': final String category,
      'subject': final String subject,
      'created': final String created,
      'read': final Object? read,
    }) {
      final kind = NoticeKind.values
          .where((item) => item.name == category)
          .firstOrNull;
      final createdAt = DateTime.tryParse(created);
      final readAt = read is String ? DateTime.tryParse(read) : null;
      if (kind == null ||
          !validSubject(subject) ||
          createdAt == null ||
          (read != null && readAt == null) ||
          !id.startsWith('${kind.name}:')) {
        return null;
      }
      final suffix = id.substring(kind.name.length + 1);
      if (kind.unique) {
        if (suffix != subject) return null;
      } else if (!_occurrencePattern.hasMatch(suffix)) {
        return null;
      }
      return InAppNotice(
        id: id,
        kind: kind,
        subject: subject,
        createdAt: createdAt,
        readAt: readAt,
      );
    }
    return null;
  }

  InAppNotice markRead(DateTime now) => InAppNotice(
    id: id,
    kind: kind,
    subject: subject,
    createdAt: createdAt,
    readAt: readAt ?? now,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'subject': subject,
    'created': createdAt.toUtc().toIso8601String(),
    'read': readAt?.toUtc().toIso8601String(),
  };
}
