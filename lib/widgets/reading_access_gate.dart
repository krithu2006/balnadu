import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/retired_story_history.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'quiet_hours_blocker.dart';

ParentService? get _parent =>
    Get.isRegistered<ParentService>() ? Get.find<ParentService>() : null;

bool get quietHoursBlockReading => _parent?.quietHoursBlockAccess ?? false;

int? get _dailyLimitSeconds {
  final parent = _parent;
  if (parent == null || !parent.dailyLimitEnforced.value) return null;
  final minutes = parent.dailyLimitMinutes.value;
  return minutes > 0 ? minutes * 60 : null;
}

bool get reachedDailyReadingLimit {
  final limit = _dailyLimitSeconds;
  return limit != null &&
      Get.find<ProgressService>().readingSecondsForLimit >= limit;
}

class StoryUnavailableNotice extends StatelessWidget {
  const StoryUnavailableNotice({super.key});

  @override
  Widget build(BuildContext context) =>
      const _ReadingNotice(title: 'story_unavailable');
}

/// The reader takes ownership before constructing any story or comic content.
/// Only time spent in the foreground reader counts toward the child's target.
class ReadingAccessGate extends StatefulWidget {
  const ReadingAccessGate({
    super.key,
    required this.storyId,
    required this.kind,
    required this.builder,
  });

  final String storyId;
  final ReadingTimeKind kind;
  final WidgetBuilder builder;

  @override
  State<ReadingAccessGate> createState() => _ReadingAccessGateState();
}

class _ReadingAccessGateState extends State<ReadingAccessGate>
    with WidgetsBindingObserver {
  final _profiles = Get.find<ProfileService>();
  final _progress = Get.find<ProgressService>();
  final _elapsed = Stopwatch();
  late final String _profileId;
  late final bool Function()? _target;
  late bool _foreground;
  bool _top = false;
  bool _queued = false;
  Timer? _checkpoint;
  var _settled = Duration.zero;
  DateTime? _day;

  bool get _ownsReader =>
      _profiles.activeProfileId.value == _profileId &&
      (_target?.call() ?? true);

  @override
  void initState() {
    super.initState();
    _profileId = _profiles.activeProfileId.value;
    _target = _parent?.captureTarget(includeSession: false);
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncClock();
  }

  void _saveTime(DateTime now) {
    if (!_ownsReader) return;
    final seconds = (_elapsed.elapsed - _settled).inSeconds;
    if (seconds == 0) return;
    final duration = Duration(seconds: seconds);
    _settled += duration;
    _progress.addReadingTime(
      duration,
      storyId: widget.storyId,
      kind: widget.kind,
      countTowardToday: _day == DateUtils.dateOnly(now),
    );
  }

  void _syncClock() {
    _checkpoint?.cancel();
    final now = DateTime.now();
    _saveTime(now);
    if (!_ownsReader || !_foreground || !_top || quietHoursBlockReading) {
      _elapsed.stop();
      _progress.settleReadingSeconds(this);
      return;
    }

    final day = DateUtils.dateOnly(now);
    final limit = _dailyLimitSeconds;
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _day = day;
    if (limit == null) {
      _progress.settleReadingSeconds(this);
      _elapsed.start();
      return;
    }

    final secondsLeft = limit - _progress.readingSecondsForLimit;
    if (secondsLeft <= 0) {
      _elapsed.stop();
      _progress.settleReadingSeconds(this);
      _checkpoint = Timer(midnight.difference(now), _newDay);
      return;
    }
    final untilMidnight = midnight.difference(now);
    final slice = math.min(
      math.min(15, secondsLeft),
      (untilMidnight.inMilliseconds / 1000).ceil(),
    );
    _progress.reserveReadingSeconds(this, slice, () => mounted && _ownsReader);
    _elapsed.start();
    final nextCheckpoint =
        Duration(seconds: slice) - (_elapsed.elapsed - _settled);
    _checkpoint = nextCheckpoint < untilMidnight
        ? Timer(nextCheckpoint, _syncClock)
        : Timer(untilMidnight, _newDay);
  }

  void _newDay() {
    if (!mounted) return;
    setState(() {});
    _syncClock();
  }

  void _syncAfterBuild() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (mounted) _syncClock();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _checkpoint?.cancel();
    _elapsed.stop();
    // Disposal runs under Flutter's tree lock. A whole second of reading
    // changes observable progress, so publish it once the tree is unlocked.
    final seconds = (_elapsed.elapsed - _settled).inSeconds;
    if (seconds > 0 && _ownsReader) {
      final storyId = widget.storyId;
      final kind = widget.kind;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_ownsReader && !_progress.isClosed) {
          _progress.addReadingTime(
            Duration(seconds: seconds),
            storyId: storyId,
            kind: kind,
            countTowardToday: _day == DateUtils.dateOnly(DateTime.now()),
          );
        }
        _progress.settleReadingSeconds(this);
      });
    } else {
      _progress.settleReadingSeconds(this);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isRetiredStory(widget.storyId)) {
      return const StoryUnavailableNotice();
    }
    _top = ModalRoute.isCurrentOf(context) != false;
    return Obx(() {
      _syncAfterBuild();
      if (!_ownsReader) {
        return const _ReadingNotice(
          key: ValueKey('reading_profile_changed_notice'),
          title: 'reading_profile_changed',
        );
      }
      if (quietHoursBlockReading) {
        return const Scaffold(body: Stack(children: [QuietHoursBlocker()]));
      }
      if (reachedDailyReadingLimit) {
        return const _ReadingNotice(
          key: ValueKey('daily_reading_limit_notice'),
          title: 'reading_limit_reached_title',
          detail: 'reading_limit_reached_message',
        );
      }
      return widget.builder(context);
    });
  }
}

class _ReadingNotice extends StatelessWidget {
  const _ReadingNotice({super.key, required this.title, this.detail});

  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: GlassSurface(
              lens: Lens.card,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (detail case final message?) ...[
                    const SizedBox(height: 8),
                    Text(message.tr, textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(
                      MaterialLocalizations.of(context).backButtonTooltip,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
