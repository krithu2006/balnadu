import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/parent_service.dart';
import '../../../services/profile_service.dart';
import '../../../utils/request_accepted_haptic.dart';
import '../../../widgets/glass.dart';
import '../../../widgets/reading_access_gate.dart';
import 'access.dart';
import 'grove_connection_board.dart';
import 'grove_content.dart';
import 'grove_learning.dart';
import 'grove_widgets.dart';

enum _GrovePage {
  entrance,
  map,
  station,
  practice,
  match,
  sequence,
  assessment,
  assessmentResult,
  album,
  complete,
}

/// Modern interactive Banyan Grove Jain educational game (private review
/// edition for the first four candidate records only).
///
/// Production builds keep [banyanReligiousContentApproved] = false and
/// [banyanPrivateReview] = false, so this screen refuses to expose candidate
/// content outside an explicitly requested private review build.
class BanyanGroveScreen extends StatefulWidget {
  const BanyanGroveScreen({
    super.key,
    this.profileIdOverride,
    this.isCurrentOverride,
    this.initialLocaleOverride,
  });

  /// Optional test harness hooks; normal navigation captures [ProfileService].
  final String? profileIdOverride;
  final bool Function()? isCurrentOverride;
  final Locale? initialLocaleOverride;

  @override
  State<BanyanGroveScreen> createState() => _BanyanGroveScreenState();
}

class _BanyanGroveScreenState extends State<BanyanGroveScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  ProfileService? _profiles;
  late final String _owner;
  late final bool Function() _workspace;
  late final bool Function()? _parentTarget;

  late final List<BanyanGroveRecord> _records = activeBanyanGroveRecords;
  late final BanyanGroveProgress _progress = BanyanGroveProgress(records: _records);
  BanyanGroveStore? _store;

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  final PageController _albumPager = PageController();

  _GrovePage _page = _GrovePage.entrance;
  _GrovePage _pageBeforeAlbum = _GrovePage.map;
  int _stationIndex = 0;
  bool _stationRevealed = false;
  bool _spotlight = false;
  bool _showMechanicHint = false;
  bool _foreground = true;
  bool _loading = true;
  bool _warmedAssets = false;
  bool _saveFailed = false;

  // Guided practice state (kept distinct from independent assessment).
  GroveQuestion? _practiceQuestion;
  String? _practiceChoice;
  bool? _practiceCorrect;
  bool _practiceUsedHint = false;
  int _practiceCursor = 0;

  // Sequence trail state (1 -> 2 -> 3 -> 4 along forest path).
  int _sequenceStep = 0;
  bool _sequenceRetry = false;
  bool _sequenceHint = false;

  // Neutral-until-submit final assessment state.
  List<GroveQuestion> _assessment = const <GroveQuestion>[];
  final Map<int, String> _assessmentSelections = <int, String>{};
  int _assessmentIndex = 0;
  int _assessmentCorrectCount = 0;
  int _assessmentIndependentPairs = 0;

  // Album index.
  int _albumIndex = 0;

  bool get _hasAccess =>
      banyanPrivateReview || banyanReligiousContentApproved;

  bool get _owns {
    if (widget.isCurrentOverride != null) return widget.isCurrentOverride!();
    final p = _profiles;
    if (p == null) return false;
    return _owner.isNotEmpty &&
        _owner == p.activeProfileId.value &&
        _workspace() &&
        (_parentTarget?.call() ?? true);
  }

  bool get _allowed =>
      _hasAccess &&
      _owns &&
      !quietHoursBlockReading &&
      !reachedDailyReadingLimit;

  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  String get _lang =>
      (widget.initialLocaleOverride ??
              Get.locale ??
              Localizations.maybeLocaleOf(context) ??
              const Locale('en'))
          .languageCode;

  String _t(GroveCopy copy) => groveText(copy, _lang);

  @override
  void initState() {
    super.initState();
    final hasProfileService = Get.isRegistered<ProfileService>();
    if (widget.profileIdOverride != null) {
      _owner = widget.profileIdOverride!;
      _workspace = () => true;
      _parentTarget = null;
    } else if (hasProfileService) {
      _profiles = Get.find<ProfileService>();
      _owner = _profiles!.activeProfileId.value;
      _workspace = _profiles!.captureWorkspace();
      _parentTarget = Get.isRegistered<ParentService>()
          ? Get.find<ParentService>().captureTarget(includeSession: false)
          : null;
    } else {
      _owner = '';
      _workspace = () => false;
      _parentTarget = null;
    }

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground =
        lifecycle != AppLifecycleState.paused &&
        lifecycle != AppLifecycleState.hidden &&
        lifecycle != AppLifecycleState.inactive;
    WidgetsBinding.instance.addObserver(this);

    if (_hasAccess && _records.isNotEmpty && _owns) {
      _loadProgress();
    } else {
      _loading = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbient();
    if (!_warmedAssets && _hasAccess && _records.isNotEmpty) {
      _warmedAssets = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _precacheUpcoming());
    }
  }

  Future<void> _precacheUpcoming() async {
    if (!mounted || !_foreground) return;
    for (final file in const ['clearing', 'fork', 'bench', 'completion']) {
      if (!mounted || !_foreground) return;
      await precacheImage(groveSceneImage(context, file), context);
    }
    for (final record in _records) {
      if (!mounted || !_foreground) return;
      await precacheImage(
        ResizeImage.resizeIfNeeded(512, null, AssetImage(record.assetPath)),
        context,
      );
    }
  }

  void _syncAmbient() {
    if (!_foreground || _reduced || !_allowed || !(ModalRoute.isCurrentOf(context) ?? true)) {
      _ambient.stop();
      return;
    }
    if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    _foreground = state == AppLifecycleState.resumed;
    _syncAmbient();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || !_owns) return;
    final store = BanyanGroveStore(prefs, _owner, () => mounted && _allowed);
    await store.load(_progress);
    if (!mounted) return;
    setState(() {
      _store = store;
      _loading = false;
    });
  }

  Future<void> _persist() async {
    final store = _store;
    if (store == null || !store.valid) return;
    var ok = false;
    try {
      ok = await store.save(_progress);
    } catch (_) {
      ok = false;
    }
    if (mounted && _saveFailed == ok) {
      setState(() => _saveFailed = !ok);
    }
  }

  void _mutate(VoidCallback action) {
    if (!_allowed) return;
    setState(action);
    unawaited(_persist());
  }

  void _openPage(_GrovePage next) {
    if (!_allowed) return;
    requestAcceptedSelectionHaptic();
    setState(() => _page = next);
  }

  void _openStation(int index) {
    if (!_allowed || index < 0 || index >= _records.length) return;
    requestAcceptedSelectionHaptic();
    final alreadyExplored = _progress.explored.contains(_records[index].id);
    setState(() {
      _stationIndex = index;
      _stationRevealed = alreadyExplored;
      _spotlight = false;
      _showMechanicHint = false;
      _page = _GrovePage.station;
    });
  }

  void _onStationRevealed() {
    if (!_allowed) return;
    requestAcceptedLightHaptic();
    final id = _records[_stationIndex].id;
    _mutate(() {
      _stationRevealed = true;
      _progress.markExplored(id);
    });
  }

  void _startPractice() {
    if (!_progress.canPractice) return;
    final exploredList = _records
        .where((r) => _progress.explored.contains(r.id))
        .toList();
    final rec = exploredList[_practiceCursor % exploredList.length];
    final dir = _practiceCursor.isEven
        ? GroveRecallDirection.forward
        : GroveRecallDirection.reverse;
    final q = _progress.buildQuestion(rec.id, dir);
    if (q == null) return;
    setState(() {
      _practiceQuestion = q;
      _practiceChoice = null;
      _practiceCorrect = null;
      _practiceUsedHint = false;
      _page = _GrovePage.practice;
    });
  }

  void _answerPractice(String id) {
    final q = _practiceQuestion;
    if (q == null || _practiceCorrect == true) return;
    final ok = id == q.recordId;
    if (ok) {
      requestAcceptedLightHaptic();
    } else {
      requestAcceptedSelectionHaptic();
    }
    _mutate(() {
      _practiceChoice = id;
      _practiceCorrect = ok;
      _progress.recordGuided(q.recordId, ok, usedHint: _practiceUsedHint);
    });
  }

  void _nextPractice() {
    _practiceCursor++;
    _startPractice();
  }

  void _startSequence() {
    if (!_progress.canTrail) return;
    setState(() {
      _sequenceStep = 0;
      _sequenceRetry = false;
      _sequenceHint = false;
      _page = _GrovePage.sequence;
    });
  }

  void _pickSequence(BanyanGroveRecord chosen) {
    if (_sequenceStep >= _records.length) return;
    final expected = _records[_sequenceStep];
    if (chosen.id == expected.id) {
      requestAcceptedLightHaptic();
      _mutate(() {
        _sequenceStep++;
        _sequenceRetry = false;
        _sequenceHint = false;
        if (_sequenceStep >= _records.length) {
          _progress.markSequenceCompleted();
        }
      });
    } else {
      requestAcceptedSelectionHaptic();
      setState(() => _sequenceRetry = true);
    }
  }

  void _startAssessment() {
    if (!_progress.canAssess) return;
    final items = _progress.buildAssessment();
    if (items.isEmpty) return;
    setState(() {
      _assessment = items;
      _assessmentSelections.clear();
      _assessmentIndex = 0;
      _page = _GrovePage.assessment;
    });
  }

  void _submitAssessment() {
    if (_assessment.isEmpty) return;
    var correctCount = 0;
    _mutate(() {
      for (var i = 0; i < _assessment.length; i++) {
        final q = _assessment[i];
        final picked = _assessmentSelections[i];
        if (picked != null && _progress.submitAssessmentAnswer(q, picked)) {
          correctCount++;
        }
      }
      _progress.finalizeAssessment();
      _assessmentCorrectCount = correctCount;
      _assessmentIndependentPairs = _progress.recalledCount;
      _page = _GrovePage.assessmentResult;
    });
    requestAcceptedLightHaptic();
  }

  void _openAlbum([int? index]) {
    if (!_allowed) return;
    final maxIdx = _records.isEmpty ? 0 : _records.length - 1;
    final target = (index ?? _albumIndex).clamp(0, maxIdx).toInt();
    setState(() {
      if (_page != _GrovePage.album) _pageBeforeAlbum = _page;
      _albumIndex = target;
      _page = _GrovePage.album;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_albumPager.hasClients) _albumPager.jumpToPage(target);
    });
  }

  void _handleBack() {
    if (!_allowed || _page == _GrovePage.entrance) {
      Navigator.of(context).maybePop();
      return;
    }
    if (_page == _GrovePage.album) {
      setState(() => _page = _pageBeforeAlbum);
      return;
    }
    if (_page == _GrovePage.map) {
      setState(() => _page = _GrovePage.entrance);
      return;
    }
    setState(() => _page = _GrovePage.map);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ambient.dispose();
    _albumPager.dispose();
    super.dispose();
  }

  String get _plateForPage => switch (_page) {
    _GrovePage.entrance => 'entrance',
    _GrovePage.map => 'fork',
    _GrovePage.station =>
      _records[_stationIndex].mechanic == StationMechanic.woodenSlider
          ? 'stream'
          : 'clearing',
    _GrovePage.practice || _GrovePage.match => 'canopy-wide',
    _GrovePage.sequence => 'completion',
    _GrovePage.assessment || _GrovePage.assessmentResult => 'clearing',
    _GrovePage.album => 'canopy-wide',
    _GrovePage.complete => 'completion',
  };

  String get _headerTitle => switch (_page) {
    _GrovePage.entrance => _t(banyanSubtitle),
    _GrovePage.map => _t(banyanTitle),
    _GrovePage.station =>
      '${_records[_stationIndex].sequence} · ${_t(_records[_stationIndex].lanchhana)}',
    _GrovePage.practice => _t(banyanPracticeLabel),
    _GrovePage.match => _t(banyanMatchLabel),
    _GrovePage.sequence => _t(banyanTrailLabel),
    _GrovePage.assessment || _GrovePage.assessmentResult => _t(banyanAssessLabel),
    _GrovePage.album => _t(banyanAlbumTitle),
    _GrovePage.complete => _t(banyanTitle),
  };

  @override
  Widget build(BuildContext context) {
    if (!_hasAccess || _records.isEmpty) {
      return Scaffold(
        backgroundColor: groveInk,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GroveButton(
                label: _t(banyanBackLabel),
                onPressed: () => Navigator.of(context).maybePop(),
                leading: Icons.arrow_back_rounded,
              ),
            ),
          ),
        ),
      );
    }

    final body = _buildBody(context);
    return PopScope(
      canPop: _page == _GrovePage.entrance,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _handleBack();
      },
      child: Scaffold(
        backgroundColor: groveInk,
        body: widget.profileIdOverride != null || _profiles == null
            ? body
            : Obx(() {
                if (!_allowed) {
                  return SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: GroveButton(
                          label: _t(banyanBackLabel),
                          onPressed: () => Navigator.of(context).maybePop(),
                          leading: Icons.arrow_back_rounded,
                        ),
                      ),
                    ),
                  );
                }
                return body;
              }),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final reduce = _reduced;
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide =
            bounds.maxWidth >= 640 && bounds.maxWidth / bounds.maxHeight > 1.12;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed illustrated forest backdrop with gentle crossfade.
            RepaintBoundary(
              child: AnimatedSwitcher(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 380),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: SizedBox.expand(
                  key: ValueKey(_plateForPage),
                  child: groveSceneArt(
                    context,
                    wide && _page == _GrovePage.album
                        ? 'canopy-wide'
                        : _plateForPage,
                  ),
                ),
              ),
            ),
            // Soft atmospheric readability scrim (keeps forest scenery luminous).
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: switch (_page) {
                      _GrovePage.entrance => const [
                        Color(0x520f2419),
                        Color(0x1813291d),
                        Color(0x28102218),
                        Color(0xc40e2017),
                      ],
                      _GrovePage.map => const [
                        Color(0x4c102419),
                        Color(0x14102419),
                        Color(0x26102419),
                        Color(0xb80e2017),
                      ],
                      _GrovePage.album => const [
                        Color(0x780e1f16),
                        Color(0x640e1f16),
                        Color(0x6e0e1f16),
                        Color(0x8c0e1f16),
                      ],
                      _ => const [
                        Color(0x740e2017),
                        Color(0x540e2017),
                        Color(0x7c0e2017),
                        Color(0xc80d1d15),
                      ],
                    },
                    stops: const [0, 0.25, 0.65, 1],
                  ),
                ),
              ),
            ),
            // Ambient drifting golden pollen motes.
            AmbientPollenLayer(
              animation: _ambient,
              enabled: !reduce && _foreground,
            ),
            // Main page layer with transition safety (blocks hits on departing).
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: GroveGlassHeader(
                      title: _headerTitle,
                      backLabel: _t(banyanBackLabel),
                      onBack: _handleBack,
                      albumLabel: _t(banyanAlbumTitle),
                      onAlbum: () => _openAlbum(),
                      progressDone: _progress.explored.length,
                      progressTotal: _records.length,
                      showProgress:
                          _page != _GrovePage.entrance &&
                          _page != _GrovePage.album,
                    ),
                  ),
                  if (_saveFailed)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        _t((
                          'Progress could not be saved locally.',
                          'ಪ್ರಗತಿಯನ್ನು ಉಳಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
                          'प्रगति सहेजी नहीं जा सकी।',
                        )),
                        style: const TextStyle(
                          color: groveGoldBright,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  Expanded(
                    child: _loading
                        ? const Center(
                            child: CircularProgressIndicator(color: groveGold),
                          )
                        : AnimatedSwitcher(
                            duration: reduce
                                ? Duration.zero
                                : const Duration(milliseconds: 280),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeIn,
                            layoutBuilder: (current, previous) => Stack(
                              fit: StackFit.expand,
                              children: [
                                for (final prev in previous)
                                  IgnorePointer(
                                    child: ExcludeSemantics(child: prev),
                                  ),
                                ?current,
                              ],
                            ),
                            child: KeyedSubtree(
                              key: ValueKey(_page),
                              child: _pageContent(bounds.biggest, wide),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _pageContent(Size size, bool wide) => switch (_page) {
    _GrovePage.entrance => _buildEntrance(wide),
    _GrovePage.map => _buildForestMap(wide),
    _GrovePage.station => _buildStation(wide),
    _GrovePage.practice => _buildPractice(wide),
    _GrovePage.match => _buildMatch(wide),
    _GrovePage.sequence => _buildSequence(wide),
    _GrovePage.assessment => _buildAssessment(wide),
    _GrovePage.assessmentResult => _buildAssessmentResult(wide),
    _GrovePage.album => _buildAlbum(wide),
    _GrovePage.complete => _buildComplete(wide),
  };

  // --- A. Entrance ---
  Widget _buildEntrance(bool wide) {
    final butterflyAnchor = wide ? const Offset(0.56, 0.36) : const Offset(0.52, 0.42);
    return Stack(
      fit: StackFit.expand,
      children: [
        ButterflyGuide(
          anchor: butterflyAnchor,
          flutter: _ambient,
          reducedMotion: _reduced,
          size: wide ? 78 : 68,
        ),
        LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              wide ? 12 : 20,
              24,
              wide ? 16 : 20,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (bounds.maxHeight - (wide ? 28 : 40)).clamp(0.0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!banyanReligiousContentApproved)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: groveInk.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: groveGold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            _t(banyanReviewBanner),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: groveGoldBright,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      groveDisplayHeading(
                        context,
                        _t(banyanTitle),
                        size: wide ? 34 : 38,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 24,
                            child: Divider(color: groveGold, thickness: 1.2),
                          ),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                _t(banyanSubtitle),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: groveGoldBright,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 24,
                            child: Divider(color: groveGold, thickness: 1.2),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: wide ? 18 : 28),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _t(banyanLanchhanaIntro),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: grovePaper,
                            height: 1.38,
                            shadows: const [
                              Shadow(color: Colors.black87, blurRadius: 8),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: GroveButton(
                            key: const ValueKey('grove-enter'),
                            label: _t((
                              'Explore the grove',
                              'ತೋಪನ್ನು ಅನ್ವೇಷಿಸಿ',
                              'उपवन की खोज करें',
                            )),
                            primary: true,
                            leading: Icons.explore_rounded,
                            onPressed: () => _openPage(_GrovePage.map),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Offset _mapAnchor(BanyanGroveRecord r, bool wide, {bool compact = false}) =>
      wide
      ? switch (r.sequence) {
          1 => const Offset(0.14, 0.60),
          2 => const Offset(0.38, 0.36),
          3 => const Offset(0.62, 0.60),
          _ => const Offset(0.86, 0.36),
        }
      : compact
      ? switch (r.sequence) {
          1 => const Offset(0.24, 0.78),
          2 => const Offset(0.76, 0.78),
          3 => const Offset(0.24, 0.24),
          _ => const Offset(0.76, 0.24),
        }
      : r.stationAnchor;

  Offset _sequenceAnchor(
    BanyanGroveRecord r,
    bool wide, {
    bool compact = false,
  }) => wide
      ? switch (r.sequence) {
          1 => const Offset(0.14, 0.58),
          2 => const Offset(0.38, 0.36),
          3 => const Offset(0.62, 0.58),
          _ => const Offset(0.86, 0.36),
        }
      : compact
      ? switch (r.sequence) {
          1 => const Offset(0.24, 0.78),
          2 => const Offset(0.76, 0.78),
          3 => const Offset(0.24, 0.24),
          _ => const Offset(0.76, 0.24),
        }
      : r.trailAnchor;

  // --- B. Interactive Forest Map ---
  Widget _buildForestMap(bool wide) {
    final nextRec = _progress.nextToExplore ?? _records.first;

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final compact = !wide && bounds.maxHeight < 300;
              final nextAnchor = _mapAnchor(nextRec, wide, compact: compact);
              final butterflyPos = Offset(
                (nextAnchor.dx + (wide ? 0.05 : 0.09)).clamp(0.08, 0.90),
                (nextAnchor.dy - (wide ? 0.14 : 0.10)).clamp(0.08, 0.80),
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Connecting dotted golden forest footpath between 1 -> 2 -> 3 -> 4.
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _ForestPathPainter(
                        points: _records
                            .map((r) {
                              final a = _mapAnchor(r, wide, compact: compact);
                              return Offset(
                                a.dx * bounds.maxWidth,
                                a.dy * bounds.maxHeight,
                              );
                            })
                            .toList(),
                        exploredCount: _progress.explored.length,
                      ),
                    ),
                  ),
                  ButterflyGuide(
                    anchor: butterflyPos,
                    flutter: _ambient,
                    reducedMotion: _reduced,
                    size: 52,
                  ),
                  for (var i = 0; i < _records.length; i++)
                    _stationMedallion(
                      bounds.biggest,
                      i,
                      nextRec.id == _records[i].id,
                      wide,
                      compact: compact,
                    ),
                ],
              );
            },
          ),
        ),
        // Compact Liquid Glass activity dock along the bottom safe area.
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(26),
            fill: const Color(0x7c152e22),
            border: Border.all(color: groveGold.withValues(alpha: 0.42)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55081610),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_progress.allExplored)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _t((
                        'Tap a forest station (${_progress.explored.length}/4 explored)',
                        'ಒಂದು ತಾಣವನ್ನು ಮುಟ್ಟಿ (${_progress.explored.length}/4)',
                        'एक पड़ाव चुनें (${_progress.explored.length}/4)',
                      )),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: groveGoldBright,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    GroveButton(
                      key: const ValueKey('grove-dock-practice'),
                      label: _t(banyanPracticeLabel),
                      compact: true,
                      leading: Icons.visibility_outlined,
                      onPressed: _progress.canPractice ? _startPractice : null,
                    ),
                    GroveButton(
                      key: const ValueKey('grove-dock-match'),
                      label: _t(banyanMatchLabel),
                      compact: true,
                      leading: Icons.gesture_rounded,
                      onPressed: _progress.canMatch
                          ? () => _openPage(_GrovePage.match)
                          : null,
                    ),
                    GroveButton(
                      key: const ValueKey('grove-dock-trail'),
                      label: _t(banyanTrailLabel),
                      compact: true,
                      leading: Icons.route_rounded,
                      onPressed: _progress.canTrail ? _startSequence : null,
                    ),
                    GroveButton(
                      key: const ValueKey('grove-dock-assess'),
                      label: _t(banyanAssessLabel),
                      compact: true,
                      primary: _progress.canAssess,
                      leading: Icons.task_alt_rounded,
                      onPressed: _progress.canAssess ? _startAssessment : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stationMedallion(
    Size area,
    int index,
    bool isRecommended,
    bool wide, {
    bool compact = false,
  }) {
    final record = _records[index];
    final explored = _progress.explored.contains(record.id);
    final recalled = _progress.recalledBothWays(record.id);
    final anchor = _mapAnchor(record, wide, compact: compact);
    final nodeWidth = (area.width * (wide ? 0.23 : compact ? 0.44 : 0.40))
        .clamp(124.0, 184.0);
    final cx = (anchor.dx * area.width).clamp(
      nodeWidth / 2 + 8,
      area.width - nodeWidth / 2 - 8,
    );
    final cy = (anchor.dy * area.height).clamp(48.0, area.height - 52.0);

    return Positioned(
      left: cx - nodeWidth / 2,
      top: cy - 42,
      width: nodeWidth,
      child: Semantics(
        button: true,
        label:
            '${record.sequence}. ${_t(record.shortName)} — ${_t(record.lanchhana)}'
            '${explored ? ', ${_t(('explored', 'ನೋಡಲಾಗಿದೆ', 'देखा गया'))}' : ''}',
        child: GestureDetector(
          key: ValueKey('grove-station-$index'),
          onTap: () => _openStation(index),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: _reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: explored
                        ? const [Color(0xfffef0cc), Color(0xffdec084)]
                        : const [Color(0xff426b4f), Color(0xff1e3b2c)],
                  ),
                  border: Border.all(
                    color: isRecommended
                        ? groveGoldBright
                        : explored
                        ? const Color(0xffffdc94)
                        : groveGold.withValues(alpha: 0.72),
                    width: isRecommended ? 3.2 : 2.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isRecommended
                          ? const Color(0x88ffd278)
                          : const Color(0x700a1912),
                      blurRadius: isRecommended ? 18 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: explored
                    ? Padding(
                        padding: const EdgeInsets.all(7),
                        child: Image.asset(
                          record.assetPath,
                          cacheWidth: 160,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Text(
                            '${record.sequence}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                              color: groveInk,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        '${record.sequence}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          color: groveGoldBright,
                        ),
                      ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (recalled || explored)
                        ? groveGold.withValues(alpha: 0.82)
                        : groveGold.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (explored) ...[
                      Icon(
                        recalled
                            ? Icons.verified_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 13,
                        color: groveGoldBright,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        _t(record.shortName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: grovePaper,
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- C & D. Physical Station Reveal + Meaningful Learning ---
  Widget _buildStation(bool wide) {
    final record = _records[_stationIndex];
    final nextIndex = (_stationIndex + 1) % _records.length;
    final hasUnvisited = _progress.nextToExplore != null;

    final stage = _stationRevealed
        ? AnimalStudyFrame(
            record: record,
            languageCode: _lang,
            showSpotlight: _spotlight,
            maxHeight: wide ? 260 : 280,
            onTap: () => setState(() => _spotlight = !_spotlight),
          )
        : StationRevealStage(
            record: record,
            languageCode: _lang,
            revealed: _stationRevealed,
            onRevealed: _onStationRevealed,
            reducedMotion: _reduced,
          );

    final info = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!_stationRevealed) ...[
          groveDisplayHeading(
            context,
            '${_t(banyanOrdinal(record.sequence))} · ${_t(record.shortName)}',
            size: wide ? 24 : 26,
          ),
          const SizedBox(height: 8),
          Text(
            _t(record.mechanicPrompt),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: grovePaper,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          GroveButton(
            key: const ValueKey('grove-station-hint'),
            label: _t(banyanHintLabel),
            compact: true,
            leading: Icons.lightbulb_outline_rounded,
            onPressed: () => setState(() => _showMechanicHint = !_showMechanicHint),
          ),
          if (_showMechanicHint) ...[
            const SizedBox(height: 8),
            Text(
              _t(record.mechanicHint),
              textAlign: TextAlign.center,
              style: const TextStyle(color: groveGoldBright, height: 1.35),
            ),
          ],
        ] else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
            decoration: BoxDecoration(
              color: groveInk.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: groveGold.withValues(alpha: 0.6)),
            ),
            child: Text(
              '${_t(banyanOrdinal(record.sequence))} · ${_t(record.lanchhana)}',
              style: const TextStyle(
                color: groveGoldBright,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          groveDisplayHeading(context, _t(record.name), size: wide ? 23 : 26),
          const SizedBox(height: 8),
          Text(
            _t(record.sentence),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: grovePaper,
              height: 1.42,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _t(banyanAidDisclaimer),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: groveGoldBright.withValues(alpha: 0.85),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              GroveButton(
                key: const ValueKey('grove-look-closer'),
                label: _spotlight
                    ? _t(('Hide clue', 'ಸುಳಿವು ಮರೆಮಾಡಿ', 'संकेत छुपाएँ'))
                    : _t(('Look closer', 'ಹತ್ತಿರದಿಂದ ನೋಡಿ', 'ध्यान से देखें')),
                compact: true,
                leading: Icons.search_rounded,
                onPressed: () => setState(() => _spotlight = !_spotlight),
              ),
              GroveButton(
                key: const ValueKey('grove-next-station'),
                label: hasUnvisited
                    ? _t(('Next station', 'ಮುಂದಿನ ತಾಣ', 'अगला पड़ाव'))
                    : _t(('Back to Grove', 'ತೋಪಿಗೆ ಮರಳಿ', 'उपवन लौटें')),
                primary: true,
                leading: hasUnvisited
                    ? Icons.arrow_forward_rounded
                    : Icons.map_outlined,
                onPressed: hasUnvisited
                    ? () => _openStation(nextIndex)
                    : () => _openPage(_GrovePage.map),
              ),
            ],
          ),
        ],
      ],
    );

    if (wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
        child: Row(
          children: [
            Expanded(flex: 5, child: Center(child: stage)),
            const SizedBox(width: 24),
            Expanded(flex: 5, child: SingleChildScrollView(child: info)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            children: [
              stage,
              const SizedBox(height: 16),
              info,
            ],
          ),
        ),
      ),
    );
  }

  // --- E. Guided Practice (Taught-only) ---
  Widget _buildPractice(bool wide) {
    final q = _practiceQuestion;
    if (q == null) return const SizedBox.shrink();
    final target = _records.firstWhere((r) => r.id == q.recordId);
    final isForward = q.direction == GroveRecallDirection.forward;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isForward
                      ? _t((
                          'Which Lanchhana belongs to…',
                          'ಇವರ ಲಾಂಛನ ಯಾವುದು?',
                          'इनका लांछन कौन-सा है?',
                        ))
                      : _t((
                          'Which Tirthankara has this Lanchhana?',
                          'ಈ ಲಾಂಛನ ಯಾವ ತೀರ್ಥಂಕರರದು?',
                          'यह लांछन किस तीर्थंकर का है?',
                        )),
                  style: const TextStyle(color: groveGoldBright, fontSize: 13),
                ),
              ),
              const SizedBox(height: 10),
              if (isForward)
                groveDisplayHeading(
                  context,
                  _t(target.name),
                  size: 26,
                )
              else
                AnimalStudyFrame(
                  record: target,
                  languageCode: _lang,
                  maxHeight: 190,
                  showSpotlight: _practiceUsedHint,
                ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  for (final cid in q.choices)
                    _buildPracticeChoice(
                      _records.firstWhere((r) => r.id == cid),
                      isForward,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (_practiceCorrect != null)
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: groveInk.withValues(alpha: 0.86),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _practiceCorrect!
                            ? groveGoldBright
                            : const Color(0xffe6a965),
                      ),
                    ),
                    child: Text(
                      _practiceCorrect!
                          ? _t(target.sentence)
                          : _t(target.featureHint),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: grovePaper,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (_practiceCorrect != true)
                    GroveButton(
                      key: const ValueKey('grove-practice-hint'),
                      label: _t(banyanHintLabel),
                      compact: true,
                      leading: Icons.lightbulb_outline_rounded,
                      onPressed: () => setState(() => _practiceUsedHint = true),
                    ),
                  if (_practiceUsedHint && _practiceCorrect != true)
                    Text(
                      _t(target.featureHint),
                      style: const TextStyle(
                        color: groveGoldBright,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (_practiceCorrect == true)
                    GroveButton(
                      key: const ValueKey('grove-practice-next'),
                      label: _t(('Next prompt', 'ಮುಂದಿನದು', 'अगला प्रश्न')),
                      primary: true,
                      leading: Icons.arrow_forward_rounded,
                      onPressed: _nextPractice,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPracticeChoice(BanyanGroveRecord rec, bool showAnimal) {
    final isSelected = _practiceChoice == rec.id;
    final isRight = isSelected && _practiceCorrect == true;
    final isWrong = isSelected && _practiceCorrect == false;
    final border = isRight
        ? groveGoldBright
        : isWrong
        ? const Color(0xffe69f5c)
        : groveGold.withValues(alpha: 0.55);

    return SizedBox(
      width: showAnimal ? 152 : 168,
      child: Material(
        color: showAnimal ? groveParchment : groveMoss.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: ValueKey('practice-choice-${rec.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => _answerPractice(rec.id),
          child: Container(
            constraints: BoxConstraints(minHeight: showAnimal ? 124 : 62),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: border,
                width: isSelected ? 3 : 1.4,
              ),
            ),
            child: showAnimal
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 82,
                        child: Image.asset(
                          rec.assetPath,
                          cacheWidth: 320,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.park_outlined,
                            color: groveBark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _t(rec.lanchhana),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: groveInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Text(
                      _t(rec.shortName),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: grovePaper,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  // --- F. Animated Matching Board ---
  Widget _buildMatch(bool wide) {
    final taught = _records.where((r) => _progress.explored.contains(r.id)).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Text(
                _t((
                  'Tap a Tirthankara name, then tap the matching animal picture.',
                  'ತೀರ್ಥಂಕರರ ಹೆಸರು ಮುಟ್ಟಿ, ನಂತರ ಸರಿಯಾದ ಪ್ರಾಣಿ ಚಿತ್ರವನ್ನು ಮುಟ್ಟಿ.',
                  'तीर्थंकर का नाम चुनें, फिर सही पशु चित्र छुएँ।',
                )),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: grovePaper,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              GroveIllustrationMatchBoard(
                records: taught,
                languageCode: _lang,
                reducedMotion: _reduced,
                selectedPrompt: _t((
                  'Now tap the matching animal.',
                  'ಈಗ ಸರಿಯಾದ ಪ್ರಾಣಿ ಚಿತ್ರವನ್ನು ಮುಟ್ಟಿ.',
                  'अब सही पशु चित्र छुएँ।',
                )),
                matchedPrompt: _t((
                  'Matched!',
                  'ಸರಿಯಾಗಿ ಜೋಡಿಸಿದ್ದೀರಿ!',
                  'सही मिलान!',
                )),
                retryPrompt: _t((
                  'Look closely and try another picture.',
                  'ಹತ್ತಿರದಿಂದ ನೋಡಿ, ಇನ್ನೊಂದು ಚಿತ್ರ ಪ್ರಯತ್ನಿಸಿ.',
                  'ध्यान से देखकर दूसरा चित्र चुनें।',
                )),
                undoLabel: _t(banyanUndoLabel),
                resetLabel: _t(('Reset', 'ಮತ್ತೆ ಆರಂಭಿಸಿ', 'फिर से')),
                onAttempt: (nameId, pictureId, correct) {
                  if (correct) {
                    requestAcceptedLightHaptic();
                  } else {
                    requestAcceptedSelectionHaptic();
                  }
                  _mutate(
                    () => _progress.recordMatchAttempt(nameId, pictureId, correct),
                  );
                },
                onAllMatched: () => requestAcceptedLightHaptic(),
              ),
              const SizedBox(height: 8),
              GroveButton(
                label: _t(('Back to Grove', 'ತೋಪಿಗೆ ಮರಳಿ', 'उपवन लौटें')),
                leading: Icons.map_outlined,
                onPressed: () => _openPage(_GrovePage.map),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- G. Interactive Sequence Trail (1 -> 2 -> 3 -> 4) ---
  Widget _buildSequence(bool wide) {
    final done = _sequenceStep >= _records.length;
    final currentRec = done ? _records.last : _records[_sequenceStep];

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final compact = !wide && bounds.maxHeight < 280;
              final curAnchor = _sequenceAnchor(currentRec, wide, compact: compact);
              final butterflyAnchor = Offset(
                (curAnchor.dx + (wide ? 0.05 : 0.12)).clamp(0.08, 0.90),
                (curAnchor.dy - (wide ? 0.14 : 0.08)).clamp(0.08, 0.80),
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _ForestPathPainter(
                        points: _records.map((r) {
                          final a = _sequenceAnchor(r, wide, compact: compact);
                          return Offset(
                            a.dx * bounds.maxWidth,
                            a.dy * bounds.maxHeight,
                          );
                        }).toList(),
                        exploredCount: _sequenceStep,
                      ),
                    ),
                  ),
                  ButterflyGuide(
                    anchor: butterflyAnchor,
                    flutter: _ambient,
                    reducedMotion: _reduced,
                    size: 54,
                  ),
                  for (var i = 0; i < _records.length; i++)
                    _trailPost(bounds.biggest, i, wide, compact: compact),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(24),
            fill: const Color(0x88152e22),
            border: Border.all(color: groveGold.withValues(alpha: 0.45)),
            boxShadow: const [],
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  done
                      ? _t((
                          'You walked the full order 1 → 4!',
                          '1 ರಿಂದ 4 ರ ಕ್ರಮವನ್ನು ಪೂರ್ಣಗೊಳಿಸಿದಿರಿ!',
                          'आपने 1 से 4 का पूरा क्रम पूरा किया!',
                        ))
                      : _t((
                          'Who is the ${_t(banyanOrdinal(_sequenceStep + 1))} Tirthankara?',
                          '${_t(banyanOrdinal(_sequenceStep + 1))} ತೀರ್ಥಂಕರರು ಯಾರು?',
                          '${_t(banyanOrdinal(_sequenceStep + 1))} तीर्थंकर कौन हैं?',
                        )),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: groveGoldBright,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                if (_sequenceRetry && !done) ...[
                  const SizedBox(height: 5),
                  Text(
                    _t((
                      'Look for the ${_t(banyanOrdinal(_sequenceStep + 1))} Lanchhana: ${_t(currentRec.lanchhana)}.',
                      '${_t(banyanOrdinal(_sequenceStep + 1))} ಲಾಂಛನ: ${_t(currentRec.lanchhana)}.',
                      '${_t(banyanOrdinal(_sequenceStep + 1))} लांछन: ${_t(currentRec.lanchhana)}।',
                    )),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: grovePaper, fontSize: 12.5),
                  ),
                ],
                if (_sequenceHint && !done) ...[
                  const SizedBox(height: 4),
                  Text(
                    _t(currentRec.featureHint),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: grovePaper, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 10),
                if (!done) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final rec in _records.reversed)
                        GroveButton(
                          key: ValueKey('seq-choice-${rec.id}'),
                          label: _t(rec.shortName),
                          compact: true,
                          onPressed: _sequenceStep > _records.indexOf(rec)
                              ? null
                              : () => _pickSequence(rec),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => setState(() => _sequenceHint = true),
                    style: TextButton.styleFrom(
                      foregroundColor: groveGoldBright,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                    label: Text(_t(banyanHintLabel)),
                  ),
                ] else
                  GroveButton(
                    key: const ValueKey('seq-done-btn'),
                    label: _progress.canAssess
                        ? _t(banyanAssessLabel)
                        : _t(('Back to Grove', 'ತೋಪಿಗೆ ಮರಳಿ', 'उपवन लौटें')),
                    primary: true,
                    onPressed: _progress.canAssess
                        ? _startAssessment
                        : () => _openPage(_GrovePage.map),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _trailPost(
    Size area,
    int index,
    bool wide, {
    bool compact = false,
  }) {
    final rec = _records[index];
    final placed = index < _sequenceStep;
    final active = index == _sequenceStep;
    final anchor = _sequenceAnchor(rec, wide, compact: compact);
    final x = (anchor.dx * area.width).clamp(64.0, area.width - 64.0);
    final y = (anchor.dy * area.height).clamp(40.0, area.height - 40.0);

    return Positioned(
      left: x - 64,
      top: y - 36,
      width: 128,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: placed ? groveParchment : groveInk.withValues(alpha: 0.85),
              border: Border.all(
                color: active || placed ? groveGoldBright : groveGold.withValues(alpha: 0.45),
                width: active ? 3 : 2,
              ),
              boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
            ),
            alignment: Alignment.center,
            child: placed
                ? Padding(
                    padding: const EdgeInsets.all(6),
                    child: Image.asset(rec.assetPath, cacheWidth: 120, fit: BoxFit.contain),
                  )
                : Text(
                    '${rec.sequence}',
                    style: TextStyle(
                      color: active ? groveGoldBright : grovePaper,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
          ),
          if (placed) ...[
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: groveInk.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _t(rec.shortName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: grovePaper, fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- H. Final Neutral-Until-Submit Assessment ---
  Widget _buildAssessment(bool wide) {
    if (_assessment.isEmpty) return const SizedBox.shrink();
    final q = _assessment[_assessmentIndex];
    final target = _records.firstWhere((r) => r.id == q.recordId);
    final isForward = q.direction == GroveRecallDirection.forward;
    final picked = _assessmentSelections[_assessmentIndex];
    final allAnswered = _assessmentSelections.length == _assessment.length;
    final last = _assessmentIndex == _assessment.length - 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Text(
                '${_assessmentIndex + 1} / ${_assessment.length}',
                style: const TextStyle(
                  color: groveGoldBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isForward
                    ? _t((
                        'Choose the matching Lanchhana',
                        'ಸರಿಯಾದ ಲಾಂಛನ ಆರಿಸಿ',
                        'सही लांछन चुनें',
                      ))
                    : _t((
                        'Choose the matching Tirthankara',
                        'ಸರಿಯಾದ ತೀರ್ಥಂಕರರನ್ನು ಆರಿಸಿ',
                        'सही तीर्थंकर चुनें',
                      )),
                style: const TextStyle(color: grovePaper, fontSize: 14),
              ),
              const SizedBox(height: 8),
              if (isForward)
                groveDisplayHeading(context, _t(target.name), size: 25)
              else
                AnimalStudyFrame(
                  record: target,
                  languageCode: _lang,
                  maxHeight: 185,
                ),
              const SizedBox(height: 14),
              // Selections stay intentionally NEUTRAL until final submission.
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  for (final cid in q.choices)
                    _buildNeutralAssessmentChoice(
                      _records.firstWhere((r) => r.id == cid),
                      isForward,
                      picked == cid,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GroveButton(
                    label: _t(banyanBackLabel),
                    compact: true,
                    onPressed: _assessmentIndex > 0
                        ? () => setState(() => _assessmentIndex--)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  if (!last)
                    GroveButton(
                      key: const ValueKey('assess-next'),
                      label: _t(banyanContinueLabel),
                      primary: picked != null,
                      onPressed: picked != null
                          ? () => setState(() => _assessmentIndex++)
                          : null,
                    )
                  else
                    GroveButton(
                      key: const ValueKey('assess-submit'),
                      label: _t(('Submit check', 'ಸಲ್ಲಿಸಿ', 'जमा करें')),
                      primary: allAnswered,
                      onPressed: allAnswered ? _submitAssessment : null,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNeutralAssessmentChoice(
    BanyanGroveRecord rec,
    bool showAnimal,
    bool selected,
  ) {
    return SizedBox(
      width: showAnimal ? 150 : 168,
      child: Material(
        color: showAnimal
            ? (selected ? const Color(0xffe9d5a8) : groveParchment)
            : (selected ? const Color(0xff426a51) : groveMoss.withValues(alpha: 0.90)),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: ValueKey('assess-choice-${rec.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            requestAcceptedSelectionHaptic();
            setState(() => _assessmentSelections[_assessmentIndex] = rec.id);
          },
          child: Container(
            constraints: BoxConstraints(minHeight: showAnimal ? 120 : 60),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? groveGoldBright : groveGold.withValues(alpha: 0.42),
                width: selected ? 2.6 : 1.2,
              ),
            ),
            child: showAnimal
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 80,
                        child: Image.asset(
                          rec.assetPath,
                          cacheWidth: 300,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.park_outlined,
                            color: groveBark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _t(rec.lanchhana),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: groveInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Text(
                      _t(rec.shortName),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: grovePaper,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildAssessmentResult(bool wide) {
    final toRevise = _records
        .where((r) => !_progress.recalledBothWays(r.id))
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              groveDisplayHeading(
                context,
                _t(('Recall Summary', 'ನೆನಪು ಸಾರಾಂಶ', 'याद सारांश')),
                size: 28,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.80),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: groveGold.withValues(alpha: 0.55)),
                ),
                child: Column(
                  children: [
                    _summaryRow(
                      _t(('Stations explored', 'ನೋಡಿದ ತಾಣಗಳು', 'देखे गए पड़ाव')),
                      '${_progress.explored.length} / ${_records.length}',
                    ),
                    const SizedBox(height: 8),
                    _summaryRow(
                      _t(('Questions recalled', 'ನೆನಪಿದ್ದ ಪ್ರಶ್ನೆಗಳು', 'सही याद उत्तर')),
                      '$_assessmentCorrectCount / ${_assessment.length}',
                    ),
                    const SizedBox(height: 8),
                    _summaryRow(
                      _t(('Both-way recall', 'ಎರಡೂ ದಿಕ್ಕಿನಲ್ಲಿ ನೆನಪು', 'दोनों दिशाओं में याद')),
                      '$_assessmentIndependentPairs / ${_records.length}',
                    ),
                    const SizedBox(height: 8),
                    _summaryRow(
                      _t(('Sequence trail', 'ಕ್ರಮದ ಹಾದಿ', 'क्रम राह')),
                      _progress.sequenceCompleted
                          ? _t(('Completed', 'ಪೂರ್ಣ', 'पूर्ण'))
                          : _t(('Open', 'ಬಾಕಿ', 'शेष')),
                    ),
                  ],
                ),
              ),
              if (toRevise.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  _t((
                    'Worth revisiting:',
                    'ಮತ್ತೆ ನೋಡಲು ಉಪಯುಕ್ತ:',
                    'इन्हें फिर से देखें:',
                  )),
                  style: const TextStyle(
                    color: groveGoldBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final rec in toRevise)
                      GroveButton(
                        label: '${rec.sequence}. ${_t(rec.shortName)}',
                        compact: true,
                        onPressed: () => _openStation(_records.indexOf(rec)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  GroveButton(
                    key: const ValueKey('assess-finish-complete'),
                    label: _t(banyanContinueLabel),
                    primary: true,
                    onPressed: () => _openPage(_GrovePage.complete),
                  ),
                  GroveButton(
                    label: _t(banyanAlbumTitle),
                    leading: Icons.auto_stories_outlined,
                    onPressed: () => _openAlbum(0),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(
        child: Text(label, style: const TextStyle(color: grovePaper, fontSize: 14)),
      ),
      Text(
        value,
        style: const TextStyle(
          color: groveGoldBright,
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
      ),
    ],
  );

  // --- I. Illustrated Discovery Album (Open Storybook) ---
  Widget _buildAlbum(bool wide) {
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _albumPager,
            itemCount: _records.length,
            onPageChanged: (index) => setState(() => _albumIndex = index),
            itemBuilder: (context, index) {
              final rec = _records[index];
              final content = Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                padding: EdgeInsets.all(wide ? 18 : 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xfffff8e8), Color(0xfff1e0bc)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: groveCopper, width: 2.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x880b1c13),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: wide
                    ? Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: Image.asset(
                                rec.assetPath,
                                cacheWidth: 640,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                child: _albumText(rec),
                              ),
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            SizedBox(
                              height: 230,
                              child: Image.asset(
                                rec.assetPath,
                                cacheWidth: 640,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _albumText(rec),
                          ],
                        ),
                      ),
              );
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: content,
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _records.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    key: ValueKey('album-tab-$i'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (_reduced) {
                        _albumPager.jumpToPage(i);
                      } else {
                        _albumPager.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _albumIndex
                            ? groveGold
                            : groveInk.withValues(alpha: 0.78),
                        border: Border.all(
                          color: groveGoldBright,
                          width: i == _albumIndex ? 2 : 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: i == _albumIndex ? groveInk : grovePaper,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _albumText(BanyanGroveRecord rec) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: groveBark.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '${_t(banyanOrdinal(rec.sequence))} · ${_t(rec.lanchhana)}',
          style: const TextStyle(
            color: groveBark,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      const SizedBox(height: 8),
      groveDisplayHeading(
        context,
        _t(rec.name),
        color: groveInk,
        size: 24,
      ),
      const SizedBox(height: 10),
      Text(
        _t(rec.sentence),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: const Color(0xff2a2018),
          height: 1.45,
        ),
      ),
      const SizedBox(height: 10),
      const Divider(color: Color(0x55a56433)),
      const SizedBox(height: 4),
      Text(
        _t(banyanAidDisclaimer),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: groveBark.withValues(alpha: 0.85),
          fontStyle: FontStyle.italic,
        ),
      ),
    ],
  );

  // --- J. Respectful Completion ---
  Widget _buildComplete(bool wide) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ButterflyGuide(
          anchor: const Offset(0.50, 0.24),
          flutter: _ambient,
          reducedMotion: _reduced,
          size: 64,
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 72, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  groveDisplayHeading(
                    context,
                    _t((
                      'Banyan Grove Visited',
                      'ಆಲದ ತೋಪು ಪೂರ್ಣವಾಯಿತು',
                      'बरगद उपवन पूर्ण हुआ',
                    )),
                    size: 30,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _t((
                      'You explored ${_progress.explored.length} of 4 stations and recalled ${_progress.recalledCount} of 4 associations both ways.',
                      'ನೀವು 4 ರಲ್ಲಿ ${_progress.explored.length} ತಾಣಗಳನ್ನು ನೋಡಿ, ${_progress.recalledCount} ಸಂಬಂಧಗಳನ್ನು ನೆನಪಿಸಿಕೊಂಡಿದ್ದೀರಿ.',
                      'आपने 4 में से ${_progress.explored.length} पड़ाव देखे और ${_progress.recalledCount} संबंध दोनों दिशाओं में याद किए।',
                    )),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: grovePaper,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      GroveButton(
                        label: _t(('Revisit stations', 'ತಾಣಗಳನ್ನು ಮತ್ತೆ ನೋಡಿ', 'पड़ाव फिर देखें')),
                        primary: true,
                        leading: Icons.explore_outlined,
                        onPressed: () => _openPage(_GrovePage.map),
                      ),
                      GroveButton(
                        label: _t(banyanAlbumTitle),
                        leading: Icons.auto_stories_outlined,
                        onPressed: () => _openAlbum(0),
                      ),
                      GroveButton(
                        label: _t(('Practice again', 'ಮತ್ತೆ ಅಭ್ಯಾಸ', 'फिर अभ्यास')),
                        leading: Icons.refresh_rounded,
                        onPressed: _progress.canPractice ? _startPractice : null,
                      ),
                      GroveButton(
                        label: _t(('Leave grove', 'ಹೊರಡಿ', 'उपवन से लौटें')),
                        leading: Icons.arrow_back_rounded,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ForestPathPainter extends CustomPainter {
  const _ForestPathPainter({
    required this.points,
    required this.exploredCount,
  });

  final List<Offset> points;
  final int exploredCount;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final basePaint = Paint()
      ..color = const Color(0x66f0c072)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final donePaint = Paint()
      ..color = const Color(0xddffdfa0)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + (i.isEven ? 18 : -18));
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
      canvas.drawPath(path, i < exploredCount - 1 ? donePaint : basePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ForestPathPainter old) {
    if (old.exploredCount != exploredCount ||
        old.points.length != points.length) {
      return true;
    }
    for (var i = 0; i < points.length; i++) {
      if (old.points[i] != points[i]) return true;
    }
    return false;
  }
}
