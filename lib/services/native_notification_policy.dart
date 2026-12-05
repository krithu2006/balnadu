import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:timezone/timezone.dart' as tz;

enum NativeNoticeKind { reading, achievement, library }

typedef NativeNoticeScope = ({String? uid, String child});

class NativeNoticeTap {
  const NativeNoticeTap(this.kind, this.token);
  final NativeNoticeKind kind;
  final String token;

  static final _token = RegExp(r'^[a-f0-9]{32}$');

  String encode() => 'v1:${kind.name}:$token';

  static NativeNoticeTap? decode(String? raw) {
    if (raw == null || raw.length > 60) return null;
    final parts = raw.split(':');
    if (parts.length != 3 ||
        parts.first != 'v1' ||
        parts.last.length != 32 ||
        !_token.hasMatch(parts.last)) {
      return null;
    }
    final kind = NativeNoticeKind.values
        .where((kind) => kind.name == parts[1])
        .firstOrNull;
    return kind == null ? null : NativeNoticeTap(kind, parts.last);
  }
}

String nativeNoticeScopeKey(NativeNoticeScope scope) => sha256
    .convert(utf8.encode(jsonEncode([scope.uid, scope.child])))
    .toString();

int nativeNoticeId(String token, String event) {
  final bytes = sha256.convert(utf8.encode(jsonEncode([token, event]))).bytes;
  return (((bytes[0] & 0x3f) << 24) |
          (bytes[1] << 16) |
          (bytes[2] << 8) |
          bytes[3]) +
      1;
}

bool pauseScheduledNotices(bool quietEnabled, int start, int end) =>
    quietEnabled && start != end;

tz.TZDateTime nextReminder(tz.TZDateTime now, int hour, int minute) {
  final today = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  return today.isAfter(now)
      ? today
      : tz.TZDateTime(
          now.location,
          now.year,
          now.month,
          now.day + 1,
          hour,
          minute,
        );
}
