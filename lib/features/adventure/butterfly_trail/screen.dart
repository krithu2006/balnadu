import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widget_previews.dart';
import 'package:get/get.dart';

import '../../../services/parent_service.dart';
import '../../../services/profile_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/request_accepted_haptic.dart';
import '../../../widgets/reading_access_gate.dart';
import '../banyan_grove/access.dart';
import '../banyan_grove/fixture_journey.dart';
import 'access.dart';

part 'stage.dart';
part 'fixtures.dart';

typedef _Copy = (String, String, String);

enum _Step {
  entrance('entrance'),
  clearing('clearing'),
  firstStudy('clearing'),
  fork('fork'),
  root('clearing'),
  rootLatch('clearing'),
  rootStudy('clearing'),
  stream('stream'),
  streamStudy('stream'),
  recognition('bench'),
  completion('completion');

  const _Step(this.plate);
  final String plate;
}

enum _Bend {
  root(('Root arch', 'ಬೇರು ಕಮಾನು', 'जड़ों की मेहराब')),
  stream(('Stream bend', 'ಹೊಳೆ ತಿರುವು', 'धारा का मोड़'));

  const _Bend(this.name);
  final _Copy name;
  _Bend get alternate => this == root ? stream : root;
}

enum _Study {
  rabbit(
    ('Rabbit', 'ಮೊಲ', 'खरगोश'),
    ('Notice the long ears.', 'ಉದ್ದನೆಯ ಕಿವಿಗಳನ್ನು ಗಮನಿಸಿ.', 'लंबे कान देखिए।'),
    'rabbit',
  ),
  squirrel(
    ('Squirrel', 'ಅಳಿಲು', 'गिलहरी'),
    (
      'Notice the curved, bushy tail.',
      'ಬಾಗಿದ, ದಟ್ಟವಾದ ಬಾಲವನ್ನು ಗಮನಿಸಿ.',
      'घुमावदार, घनी पूँछ देखिए।',
    ),
    'squirrel',
  ),
  pebbles(
    ('River pebbles', 'ಹೊಳೆ ಬೆಣಚುಕಲ್ಲುಗಳು', 'नदी के कंकड़'),
    (
      'Find the bands in the stone.',
      'ಕಲ್ಲಿನ ಪಟ್ಟೆಗಳನ್ನು ನೋಡಿ.',
      'पत्थर की धारियाँ देखिए।',
    ),
    'pebbles',
  );

  const _Study(this.name, this.clue, this.art);
  final _Copy name;
  final _Copy clue;
  final String art;
}

const _trailTitle = ('Lanchhana Forest', 'ಲಾಂಛನಗಳ ವನ', 'लांछन वन');
const _trailSubtitle = ('Butterfly Trail', 'ಚಿಟ್ಟೆಯ ಹಾದಿ', 'तितली की राह');
const _albumTitle = ('Discovery Album', 'ಅನ್ವೇಷಣೆಯ ಪುಸ್ತಕ', 'खोज की किताब');
const _ink = Color(0xff132d23);
const _paper = Color(0xfffff0d0);
const _gold = Color(0xffffce85);
const _root = 'assets/adventure/butterfly_trail/';

/// Only the review entry may instantiate this session. Its closed fixture
/// enum cannot accept catalog IDs or saved records from another destination.
class ButterflyTrailScreen extends StatefulWidget {
  const ButterflyTrailScreen({super.key});

  @override
  State<ButterflyTrailScreen> createState() => _ButterflyTrailScreenState();
}

class _ButterflyTrailScreenState extends State<ButterflyTrailScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _profiles = Get.find<ProfileService>();
  late final String _owner = _profiles.activeProfileId.value;
  late final bool Function() _workspace = _profiles.captureWorkspace();
  late final bool Function()? _target = Get.isRegistered<ParentService>()
      ? Get.find<ParentService>().captureTarget(includeSession: false)
      : null;

  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2650),
  );

  _Step _step = _Step.entrance;
  _Bend? _chosen;
  _Bend? _suggested;
  final Set<_Bend> _visited = {};
  bool _album = false;
  int? _page;
  bool _hint = false;
  bool _observed = false;
  bool? _matched;
  bool _mute = true;
  bool _busy = false;
  late bool _foreground;
  Timer? _breeze;
  final Set<ImageProvider> _warmed = {};
  int _warmGeneration = 0;

  bool get _owns =>
      _owner.isNotEmpty &&
      _owner == _profiles.activeProfileId.value &&
      _workspace() &&
      (_target?.call() ?? true);
  bool get _allowed =>
      _owns && !quietHoursBlockReading && !reachedDailyReadingLimit;
  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  bool get _canAct =>
      _foreground && _allowed && (ModalRoute.isCurrentOf(context) ?? true);
  _Study get _second =>
      _chosen == _Bend.root ? _Study.squirrel : _Study.pebbles;
  _Bend? get _unvisited {
    final candidate = _chosen?.alternate;
    return candidate != null && !_visited.contains(candidate)
        ? candidate
        : null;
  }

  int get _discoveries => switch (_step) {
    _Step.entrance || _Step.clearing => 0,
    _Step.firstStudy ||
    _Step.fork ||
    _Step.root ||
    _Step.rootLatch ||
    _Step.stream => 1,
    _ => 2,
  };

  String _t(_Copy label) =>
      switch ((Get.locale ?? Localizations.localeOf(context)).languageCode) {
        'kn' => label.$2,
        'hi' => label.$3,
        _ => label.$1,
      };

  @override
  void initState() {
    super.initState();
    // Capture ownership when entering, rather than on the first later action.
    if (butterflyTrailReview && Get.isRegistered<ProfileService>()) {
      _owner;
      _target;
      _workspace;
    }
    final binding = WidgetsBinding.instance;
    final lifecycle = binding.lifecycleState;
    _foreground =
        lifecycle != AppLifecycleState.paused &&
        lifecycle != AppLifecycleState.hidden &&
        lifecycle != AppLifecycleState.inactive;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreeze();
    if (butterflyTrailReview &&
        Get.isRegistered<ProfileService>() &&
        _foreground &&
        _allowed) {
      _warm();
    }
  }

  void _warm() {
    final generation = ++_warmGeneration;
    final next = switch (_step) {
      _Step.entrance => const ['clearing', 'shutter', 'shutter-right', 'latch'],
      _Step.clearing => const ['rabbit', 'fork'],
      _Step.firstStudy => const ['fork', 'stream'],
      _Step.fork => const ['screen', 'stream', 'knob'],
      _Step.root || _Step.rootLatch => const ['squirrel', 'bench'],
      _Step.stream => const ['pebbles-display', 'bench'],
      _Step.recognition => const ['completion'],
      _ => const <String>[],
    };
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      for (final name in next) {
        if (!mounted ||
            !_foreground ||
            !_allowed ||
            generation != _warmGeneration) {
          return;
        }
        final image = _trailImage(context, name);
        if (!_warmed.add(image)) continue;
        // Share the paint-time cache key and let each decode finish before
        // scheduling the next. The current scene has priority.
        await precacheImage(image, context);
      }
    });
  }

  bool get _hasBreeze =>
      _step == _Step.entrance ||
      _step == _Step.stream ||
      _step == _Step.streamStudy;

  void _syncBreeze() {
    _breeze?.cancel();
    _ambient.stop();
    if (!butterflyTrailReview ||
        !_canAct ||
        _reduced ||
        _album ||
        !_hasBreeze) {
      return;
    }
    void ripple() {
      if (mounted && _canAct && !_reduced && !_album && _hasBreeze) {
        _ambient.forward(from: 0);
      }
    }

    _breeze = Timer.periodic(const Duration(seconds: 8), (_) => ripple());
    ripple();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _cancelMotion();
    if (_foreground) _warm();
    _syncBreeze();
  }

  void _cancelMotion() {
    _busy = false;
    _motion.reset();
  }

  void _change(_Step destination) {
    _cancelMotion();
    setState(() {
      _step = destination;
      _hint = false;
      _observed = false;
      _matched = null;
    });
    _warm();
    _syncBreeze();
  }

  void _feedback() {
    requestAcceptedLightHaptic();
    if (!_mute) unawaited(SystemSound.play(SystemSoundType.click));
  }

  Future<void> _work(_Step from, _Step to) async {
    if (!_canAct || _busy || _step != from || _album) return;
    _feedback();
    if (!_reduced) {
      _busy = true;
      try {
        await _motion
            .animateTo(
              1,
              curve: Curves.easeOutCubic,
              duration: const Duration(milliseconds: 420),
            )
            .orCancel;
      } on TickerCanceled {
        return;
      } finally {
        _busy = false;
      }
    }
    if (!mounted || !_canAct || _step != from || _album) return;
    if (to == _Step.rootStudy || to == _Step.streamStudy) {
      _visited.add(_chosen!);
    }
    _change(to);
  }

  void _go(_Step to) {
    if (!_canAct || _busy || _album) return;
    _change(to);
  }

  void _choose(_Bend bend) {
    if (!_canAct || _busy || _step != _Step.fork || _album) return;
    _feedback();
    _chosen = bend;
    _change(bend == _Bend.root ? _Step.root : _Step.stream);
  }

  void _drag(double delta) {
    if (!_canAct || _busy || _step != _Step.stream || _album || _reduced) {
      return;
    }
    _motion.value = (_motion.value + delta).clamp(0.0, 1.0);
  }

  void _release() {
    if (!_canAct || _busy || _step != _Step.stream || _album) return;
    if (_motion.value >= .39) {
      unawaited(_work(_Step.stream, _Step.streamStudy));
    } else if (_motion.value > 0) {
      _motion.animateBack(0, duration: const Duration(milliseconds: 160));
    }
  }

  void _cancelDrag() {
    if (_step == _Step.stream && !_busy) _motion.reset();
  }

  void _openAlbum() {
    if (!_canAct || _busy) return;
    setState(() {
      _album = true;
      _page = null;
    });
    _syncBreeze();
  }

  void _setPage(int? page) {
    if (!_canAct || !_album) return;
    setState(() => _page = page);
  }

  void _turnPage(int offset) {
    if (_page == null) return;
    final page = _page! + offset;
    if (page >= 0 && page < _Study.values.length) _setPage(page);
  }

  void _recognize(bool correct) {
    if (!_canAct || _step != _Step.recognition) return;
    if (correct && _matched == true) return;
    setState(() => _matched = correct);
    if (correct) _feedback();
  }

  void _showHint(bool show) => setState(() => _hint = show);

  void _observe() {
    if (!_canAct || _observed) return;
    setState(() => _observed = true);
    requestAcceptedSelectionHaptic();
  }

  void _toggleSound() {
    if (_canAct) setState(() => _mute = !_mute);
  }

  void _exit() {
    if (_canAct) Navigator.of(context).pop();
  }

  void _openFixtureGrove() {
    if (!banyanFixtureReview || !_canAct) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Obx(
          () => !mounted || !_allowed
              ? const SizedBox.shrink()
              : BanyanFixtureJourney(
                  profileId: _owner,
                  isCurrent: () => mounted && _allowed,
                ),
        ),
      ),
    );
  }

  void _replay() {
    if (!_canAct || _step != _Step.completion) return;
    _suggested = _unvisited;
    _chosen = null;
    _change(_Step.clearing);
  }

  void _back() {
    if (!_allowed || _step == _Step.entrance && !_album) {
      Navigator.of(context).maybePop();
      return;
    }
    if (_album) {
      if (_page != null) {
        _setPage(null);
      } else {
        setState(() => _album = false);
        _syncBreeze();
      }
      return;
    }
    _change(switch (_step) {
      _Step.clearing => _Step.entrance,
      _Step.firstStudy => _Step.clearing,
      _Step.fork => _Step.firstStudy,
      _Step.root || _Step.stream => _Step.fork,
      _Step.rootLatch => _Step.root,
      _Step.rootStudy => _Step.rootLatch,
      _Step.streamStudy => _Step.stream,
      _Step.recognition =>
        _chosen == _Bend.root ? _Step.rootStudy : _Step.streamStudy,
      _Step.completion => _Step.recognition,
      _Step.entrance => _Step.entrance,
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _breeze?.cancel();
    _motion.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!butterflyTrailReview || !Get.isRegistered<ProfileService>()) {
      return const SizedBox.shrink();
    }
    return Obx(() {
      final allowed = _allowed;
      return PopScope(
        canPop: !allowed || _step == _Step.entrance && !_album,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _back();
        },
        child: Scaffold(
          backgroundColor: _ink,
          body: !allowed
              ? SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _TrailButton(
                        key: const ValueKey('trail-back'),
                        label: _t((
                          'Back to Jina Trails',
                          'ಜಿನರ ಹಾದಿಗಳಿಗೆ ಮರಳಿ',
                          'जिन की राहों पर लौटें',
                        )),
                        onPressed: _back,
                      ),
                    ),
                  ),
                )
              : _album
              ? _book()
              : _trail(),
        ),
      );
    });
  }
}
