import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/services/native_notification_policy.dart';
import 'package:timezone/data/latest_all.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

void main() {
  const token = '0123456789abcdef0123456789abcdef';

  test('native payload accepts only a versioned typed opaque scope', () {
    const tap = NativeNoticeTap(NativeNoticeKind.achievement, token);
    expect(
      NativeNoticeTap.decode(tap.encode())?.kind,
      NativeNoticeKind.achievement,
    );
    expect(NativeNoticeTap.decode(tap.encode())?.token, token);
    for (final raw in [
      null,
      'home',
      'v1:/parents:$token',
      'v1:library:child',
      'v2:reading:$token',
    ]) {
      expect(NativeNoticeTap.decode(raw), isNull);
    }
  });

  test('account discriminator and active token isolate the same child ID', () {
    final guest = nativeNoticeScopeKey((uid: null, child: 'profile_1'));
    final account = nativeNoticeScopeKey((
      uid: 'synthetic',
      child: 'profile_1',
    ));
    expect(guest, isNot(account));
    expect(nativeNoticeId(guest, 'daily'), nativeNoticeId(guest, 'daily'));
    expect(
      nativeNoticeId(guest, 'daily'),
      isNot(nativeNoticeId(account, 'daily')),
    );
    expect(
      nativeNoticeId(guest, 'daily'),
      isNot(nativeNoticeId(guest, 'streak')),
    );
  });

  test('same-day and overnight quiet hours pause inexact alarms entirely', () {
    expect(pauseScheduledNotices(true, 480, 600), isTrue);
    expect(pauseScheduledNotices(true, 1200, 420), isTrue);
    expect(pauseScheduledNotices(false, 1200, 420), isFalse);
    expect(pauseScheduledNotices(true, 480, 480), isFalse);
  });

  test(
    'next reminder preserves selected civil time across DST and zone changes',
    () {
      zones.initializeTimeZones();
      for (final name in ['America/New_York', 'Asia/Kolkata']) {
        final zone = tz.getLocation(name);
        final after = tz.TZDateTime(zone, 2026, 3, 7, 22);
        final next = nextReminder(after, 19, 30);
        expect((next.day, next.hour, next.minute), (8, 19, 30));
        expect(next.location.name, name);
      }
    },
  );
}
