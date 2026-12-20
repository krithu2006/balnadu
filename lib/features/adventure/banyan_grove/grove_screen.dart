import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/parent_service.dart';
import '../../../services/profile_service.dart';
import '../../../utils/request_accepted_haptic.dart';
import '../../../widgets/glass.dart';
import '../../../widgets/reading_access_gate.dart';
import 'access.dart';
import 'grove_album.dart';
import 'grove_atmosphere.dart';
import 'grove_butterfly.dart';
import 'grove_complete_album.dart';
import 'grove_config.dart';
import 'grove_connection_board.dart';
import 'grove_content.dart';
import 'grove_expansion.dart';
import 'grove_flora.dart';
import 'grove_flow_viewport.dart';
import 'grove_learning.dart';
import 'grove_regions.dart';
import 'grove_region_map.dart';
import 'grove_station_stage.dart';
import 'grove_travel.dart';
import 'grove_value_moment.dart';
import 'grove_widgets.dart';

enum _GrovePage {
  entrance,
  map,
  station,
  travel,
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
    this.regionId = banyanFirstRegionId,
    this.startAtMap = false,
    this.startAtAlbum = false,
    this.profileIdOverride,
    this.isCurrentOverride,
    this.initialLocaleOverride,
  });

  /// Optional test harness hooks; normal navigation captures [ProfileService].
  final String regionId;
  final bool startAtMap;
  final bool startAtAlbum;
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

  late final GroveRegion _region = GroveRegion(
    id: widget.regionId,
    availableRecords: activeBanyanGroveRecords,
  );
  List<BanyanGroveRecord> get _records => _region.records;
  late final BanyanGroveProgress _progress = BanyanGroveProgress(
    records: _records,
  );
  BanyanGroveStore? _store;
  SharedPreferences? _prefs;
  Set<String> _allExploredIds = <String>{};
  Set<String> _allRecalledIds = <String>{};
  Map<String, (int done, int total)> _regionCounts =
      <String, (int done, int total)>{};

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  late _GrovePage _page = widget.startAtAlbum
      ? _GrovePage.album
      : (widget.startAtMap ? _GrovePage.map : _GrovePage.entrance);
  bool _showRegionMap = false;
  _GrovePage _pageBeforeAlbum = _GrovePage.map;
  int _stationIndex = 0;
  bool _stationRevealed = false;
  bool _spotlight = false;
  bool _showMechanicHint = false;
  bool _mapListMode = false;
  bool _foreground = true;
  bool _loading = true;
  bool _warmedAssets = false;
  bool _saveFailed = false;

  // Guided practice ("Forest Spotter") state — non-repeating shuffled deck!
  GroveQuestion? _practiceQuestion;
  String? _practiceChoice;
  bool? _practiceCorrect;
  bool _practiceUsedHint = false;
  int _practiceCursor = 0;
  List<(String, GroveRecallDirection)> _practiceDeck =
      const <(String, GroveRecallDirection)>[];
  bool _showEntranceGuide = true;
  bool _entrancePlayed = false;
  late final ButterflyCompanionController _entranceButterfly =
      ButterflyCompanionController(
        initialAnchor: const Offset(0.50, 0.44),
        behavior: ButterflyBehavior.resting,
      );
  int _travelFromIndex = 0;
  int _travelToIndex = 1;

  // Sequence trail ("Walk the Grove Path") state.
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
  String? _albumEntryId;

  bool get _hasAccess => banyanPrivateReview || banyanReligiousContentApproved;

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
    for (final file in const [
      'clearing',
      'fork',
      'canopy-wide',
      'completion',
    ]) {
      if (!mounted || !_foreground) return;
      await precacheImage(groveSceneImage(context, file), context);
    }
    for (final path in [
      ..._records.map(groveStationBgAsset),
      '${groveAssets}wooden_slider_door.webp',
      '${groveAssets}foliage_curtain_left.webp',
      '${groveAssets}butterfly_wing_left.webp',
      '${groveAssets}butterfly_wing_right.webp',
      '${groveAssets}butterfly_body.webp',
    ]) {
      if (!mounted || !_foreground) return;
      await precacheImage(
        ResizeImage.resizeIfNeeded(640, null, AssetImage(path)),
        context,
      );
    }
    for (final record in _records) {
      if (!mounted || !_foreground) return;
      await precacheImage(
        ResizeImage.resizeIfNeeded(640, null, AssetImage(record.assetPath)),
        context,
      );
    }
  }

  void _syncAmbient() {
    if (!_foreground ||
        _reduced ||
        !_allowed ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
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
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || !_owns) return;
      final store = BanyanGroveStore(
        prefs,
        _owner,
        () => mounted && _allowed,
        regionId: _region.id,
      );
      await store.load(_progress);
      if (!mounted) return;
      _prefs = prefs;
      if (banyanExpansionReview) {
        final summary = await BanyanGroveStore.loadAllRegions(
          prefs,
          _owner,
          () => mounted && _allowed,
          activeBanyanGroveRecords,
        );
        if (!mounted) return;
        _allExploredIds = summary.explored;
        _allRecalledIds = summary.recalled;
        _regionCounts = summary.regionCounts;
      }
      setState(() {
        _store = store;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _saveFailed = true;
      });
    }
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

  void _syncLiveRegionSummary() {
    if (!banyanExpansionReview) return;
    _allExploredIds = {
      ..._allExploredIds.where((id) => !_records.any((r) => r.id == id)),
      ..._progress.explored,
    };
    _allRecalledIds = {
      ..._allRecalledIds.where((id) => !_records.any((r) => r.id == id)),
      for (final rec in _records)
        if (_progress.recalledBothWays(rec.id)) rec.id,
    };
    _regionCounts = {
      ..._regionCounts,
      _region.id: (_progress.explored.length, _records.length),
    };
  }

  Future<void> _refreshCrossRegionProgress() async {
    final prefs = _prefs;
    if (!banyanExpansionReview || prefs == null || !mounted || !_owns) return;
    final summary = await BanyanGroveStore.loadAllRegions(
      prefs,
      _owner,
      () => mounted && _allowed,
      activeBanyanGroveRecords,
    );
    if (!mounted) return;
    setState(() {
      _allExploredIds = summary.explored;
      _allRecalledIds = summary.recalled;
      _regionCounts = summary.regionCounts;
    });
  }

  void _mutate(VoidCallback action) {
    if (!_allowed) return;
    setState(() {
      action();
      _syncLiveRegionSummary();
    });
    unawaited(_persist());
  }

  final _matchSession = GroveMatchSession();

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

  void _travelToStation(int targetIndex) {
    if (!_allowed || targetIndex < 0 || targetIndex >= _records.length) return;
    requestAcceptedSelectionHaptic();
    setState(() {
      _travelFromIndex = _stationIndex;
      _travelToIndex = targetIndex;
      _page = _GrovePage.travel;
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
    final exploredIds = _records
        .where((r) => _progress.explored.contains(r.id))
        .map((r) => r.id)
        .toList();
    // Rebuild a balanced non-repeating deck whenever explored set changes or wraps
    final expectedLen = exploredIds.length * 2;
    if (_page != _GrovePage.practice ||
        _practiceCursor >= expectedLen ||
        _practiceDeck.length != expectedLen ||
        _practiceDeck.any((e) => !exploredIds.contains(e.$1))) {
      // Interleave forward/reverse with offset +2 (for n>=3) so no record
      // ever repeats back-to-back, including across the wrap boundary.
      exploredIds.shuffle();
      final n = exploredIds.length;
      final shift = n >= 3 ? 2 : 1;
      _practiceDeck = <(String, GroveRecallDirection)>[
        for (var i = 0; i < n; i++) ...[
          (exploredIds[i], GroveRecallDirection.forward),
          (exploredIds[(i + shift) % n], GroveRecallDirection.reverse),
        ],
      ];
      _practiceCursor = 0;
    }
    final (recId, dir) = _practiceDeck[_practiceCursor % _practiceDeck.length];
    final q = _progress.buildQuestion(recId, dir);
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
    final fromStation = index == null && _page == _GrovePage.station;
    final target = (index ?? (fromStation ? _stationIndex : _albumIndex))
        .clamp(0, maxIdx)
        .toInt();
    setState(() {
      if (_page != _GrovePage.album) _pageBeforeAlbum = _page;
      _albumIndex = target;
      _albumEntryId = fromStation ? _records[target].id : null;
      _page = _GrovePage.album;
    });
  }

  void _showAboutLanchhanaSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            child: GlassSurface.chrome(
              borderRadius: BorderRadius.circular(26),
              fill: Colors.transparent,
              border: Border.all(color: groveGold.withValues(alpha: 0.55)),
              padding: EdgeInsets.zero,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xcc123020),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      groveDisplayHeading(
                        ctx,
                        _t((
                          'About Lanchhanas',
                          'ಲಾಂಛನದ ಬಗ್ಗೆ',
                          'लांछन के बारे में',
                        )),
                        size: 22,
                        languageCode: _lang,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _t(banyanLanchhanaIntro),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: grovePaper,
                          fontSize: 15.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _t(banyanAidDisclaimer),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: groveGoldBright.withValues(alpha: 0.90),
                          fontStyle: FontStyle.italic,
                          fontSize: 13.5,
                          height: 1.38,
                        ),
                      ),
                      if (!banyanReligiousContentApproved) ...[
                        const SizedBox(height: 10),
                        Text(
                          _t(banyanReviewBanner),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: groveGoldBright,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      GroveButton(
                        label: _t(banyanCloseLabel),
                        primary: true,
                        compact: true,
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleBack() {
    if (_page == _GrovePage.album) {
      setState(() => _page = _pageBeforeAlbum);
      return;
    }
    if (_showRegionMap) {
      setState(() => _showRegionMap = false);
      return;
    }
    if (_page == _GrovePage.map && widget.startAtMap) {
      Navigator.of(context).maybePop();
      return;
    }
    if (!_allowed || _page == _GrovePage.entrance) {
      Navigator.of(context).maybePop();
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
    _entranceButterfly.dispose();
    super.dispose();
  }

  String get _plateForPage => switch (_page) {
    _GrovePage.entrance => 'entrance',
    _GrovePage.map => 'fork',
    _GrovePage.station =>
      groveStationConfigFor(_records[_stationIndex]).hasWaterShimmer
          ? 'stream'
          : 'clearing',
    _GrovePage.travel => 'clearing',
    _GrovePage.practice || _GrovePage.match => 'canopy-wide',
    _GrovePage.sequence => 'completion',
    _GrovePage.assessment || _GrovePage.assessmentResult => 'clearing',
    _GrovePage.album => 'canopy-wide',
    _GrovePage.complete => 'completion',
  };

  String _compactPillLabel(GroveCopy copy) {
    final raw = _t(copy);
    if (raw == 'Traditional Jain swastika') return 'Jain Swastika';
    final paren = raw.indexOf(' (');
    return paren > 4 ? raw.substring(0, paren) : raw;
  }

  String get _headerTitle => switch (_page) {
    _GrovePage.entrance => _t(banyanSubtitle),
    _GrovePage.map => _t(groveRegionNames[groveRegionIds.indexOf(_region.id)]),
    _GrovePage.station =>
      _stationRevealed
          ? '${_records[_stationIndex].sequence} · ${_compactPillLabel(_records[_stationIndex].lanchhana)}'
          : '${_records[_stationIndex].sequence} · ${_compactPillLabel(_records[_stationIndex].shortName)}',
    _GrovePage.travel || _GrovePage.complete => _t(
      groveRegionNames[groveRegionIds.indexOf(_region.id)],
    ),
    _GrovePage.practice => _t(banyanPracticeLabel),
    _GrovePage.match => _t(banyanMatchLabel),
    _GrovePage.sequence => _t(banyanTrailLabel),
    _GrovePage.assessment ||
    _GrovePage.assessmentResult => _t(banyanAssessLabel),
    _GrovePage.album => _t(banyanAlbumTitle),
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

    return PopScope(
      canPop:
          !_showRegionMap &&
          (_page == _GrovePage.entrance ||
              (widget.startAtMap && _page == _GrovePage.map)),
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _handleBack();
      },
      child: Scaffold(
        backgroundColor: groveInk,
        body: widget.profileIdOverride != null || _profiles == null
            ? _buildBody(context)
            : Obx(() {
                if (!_allowed) {
                  if (_ambient.isAnimating) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_allowed) _ambient.stop();
                    });
                  }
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
                return _buildBody(context);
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
            // Full-bleed illustrated 2.5D forest scenery with smooth butterfly camera crossfade.
            RepaintBoundary(
              child: AnimatedSwitcher(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 520),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => reduce
                    ? child
                    : FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 1.045,
                            end: 1.0,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                child: _page == _GrovePage.station
                    ? SizedBox.expand(
                        key: ValueKey(
                          'station-bg-${_records[_stationIndex].id}',
                        ),
                        child: Image.asset(
                          groveStationBgAsset(_records[_stationIndex]),
                          cacheWidth: 960,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) =>
                              groveSceneArt(context, _plateForPage),
                        ),
                      )
                    : _page == _GrovePage.practice ||
                          _page == _GrovePage.match ||
                          _page == _GrovePage.assessment ||
                          _page == _GrovePage.assessmentResult
                    ? SizedBox.expand(
                        key: ValueKey('grove-plate-$_page'),
                        child: Image.asset(
                          _region.id == banyanFirstRegionId
                              ? '${groveAssets}bg_meadow_arch.webp'
                              : '$groveAssets${groveRegionBackdrop(_region.id)}',
                          cacheWidth: 960,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) =>
                              groveSceneArt(context, _plateForPage),
                        ),
                      )
                    : _page == _GrovePage.map ||
                          _page == _GrovePage.sequence ||
                          _page == _GrovePage.complete
                    ? SizedBox.expand(
                        key: ValueKey('grove-region-bg-${_region.id}-$_page'),
                        child:
                            _region.id == banyanFirstRegionId &&
                                _page == _GrovePage.map
                            ? groveSceneArt(context, 'fork')
                            : Image.asset(
                                '$groveAssets${groveRegionBackdrop(_region.id)}',
                                cacheWidth: 960,
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) =>
                                    groveSceneArt(context, _plateForPage),
                              ),
                      )
                    : SizedBox.expand(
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
            // Gentle sparkling sunlight ripples on Station 2's turquoise riverbank.
            RiverShimmerLayer(
              animation: _ambient,
              enabled:
                  !reduce &&
                  _foreground &&
                  _page == _GrovePage.station &&
                  groveStationConfigFor(
                    _records[_stationIndex],
                  ).hasWaterShimmer,
            ),
            // Lightweight daylight-preserving scrim (keeps forest bright & crisp!).
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: switch (_page) {
                      _GrovePage.entrance => const [
                        Color(0x2810261a),
                        Color(0x0010261a),
                        Color(0x18102418),
                        Color(0xa60b1d13),
                      ],
                      _GrovePage.map => const [
                        Color(0x2410261a),
                        Color(0x0010261a),
                        Color(0x14102418),
                        Color(0x9a0b1d13),
                      ],
                      _GrovePage.station => const [
                        Color(0x1810261a),
                        Color(0x0010261a),
                        Color(0x560e2317),
                        Color(0xcc091a10),
                      ],
                      _GrovePage.album => const [
                        Color(0x460e2117),
                        Color(0x2e0e2117),
                        Color(0x400e2117),
                        Color(0x6e0b1b13),
                      ],
                      _GrovePage.practice || _GrovePage.match => const [
                        Color(0x6e0d2217),
                        Color(0x1e0e2418),
                        Color(0x5a0d2217),
                        Color(0xc20a1b12),
                      ],
                      _ => const [
                        Color(0x360f261a),
                        Color(0x180f261a),
                        Color(0x460d2116),
                        Color(0xb00a1b12),
                      ],
                    },
                    stops: const [0, 0.30, 0.62, 1],
                  ),
                ),
              ),
            ),
            // Subtle sunlit god-rays + drifting golden pollen (RepaintBoundary isolated).
            SunbeamShaftsLayer(
              animation: _ambient,
              enabled:
                  !reduce &&
                  _foreground &&
                  (_page == _GrovePage.entrance ||
                      _page == _GrovePage.map ||
                      _page == _GrovePage.station ||
                      _page == _GrovePage.sequence ||
                      _page == _GrovePage.complete),
            ),
            AmbientPollenLayer(
              animation: _ambient,
              enabled: !reduce && _foreground && _page != _GrovePage.travel,
            ),
            // Touch-responsive water ripples strictly on Station 2's turquoise stream band!
            if (_page == _GrovePage.station &&
                _records.isNotEmpty &&
                _stationIndex < _records.length &&
                groveStationConfigFor(_records[_stationIndex]).hasWaterShimmer)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 180,
                child: InteractiveWaterRippleZone(
                  reducedMotion: reduce,
                  semanticsLabel: _t((
                    'River water',
                    'ನದಿ ನೀರು',
                    'नदी का पानी',
                  )),
                ),
              ),
            // Gentle rippling lotus blossoms strictly on the blue river water band of Station 2!
            if (_page == _GrovePage.station &&
                _records.isNotEmpty &&
                _stationIndex < _records.length &&
                groveStationConfigFor(_records[_stationIndex]).hasWaterShimmer)
              InteractiveFloraLayer(
                specs: groveStationConfigFor(
                  _records[_stationIndex],
                ).waterFlora,
                ambient: _ambient,
                reducedMotion: reduce,
                foregroundOnly: true,
              ),
            // Foreground safe-area chrome + page content with transition safety.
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
                      infoLabel: _t((
                        'About Lanchhanas',
                        'ಲಾಂಛನದ ಬಗ್ಗೆ',
                        'लांछन के बारे में',
                      )),
                      onInfo: _showAboutLanchhanaSheet,
                      progressDone: _progress.explored.length,
                      progressTotal: _records.length,
                      showProgress:
                          _page == _GrovePage.map ||
                          _page == _GrovePage.practice ||
                          _page == _GrovePage.match ||
                          _page == _GrovePage.sequence,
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
                          fontSize: 12.5,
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
                            switchInCurve: const Interval(
                              0.44,
                              1.0,
                              curve: Curves.easeOutCubic,
                            ),
                            switchOutCurve: const Interval(
                              0.0,
                              0.40,
                              curve: Curves.easeIn,
                            ),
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

  Future<void> _visitRegion(String id, {bool openAlbum = false}) async {
    if (!_allowed) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BanyanGroveScreen(
          regionId: id,
          startAtMap: true,
          startAtAlbum: openAlbum,
          profileIdOverride: widget.profileIdOverride,
          isCurrentOverride: widget.isCurrentOverride,
          initialLocaleOverride: widget.initialLocaleOverride,
        ),
      ),
    );
    if (mounted) unawaited(_refreshCrossRegionProgress());
  }

  Widget _pageContent(Size size, bool wide) => switch (_page) {
    _GrovePage.entrance =>
      _showRegionMap
          ? GroveRegionMap(
              activeIds: activeBanyanGroveRecords
                  .map((r) => r.regionId)
                  .toSet(),
              language: _lang,
              ambient: _ambient,
              reducedMotion: _reduced,
              regionCounts: _regionCounts,
              totalDiscovered: _allExploredIds.length,
              totalPlayable: activeBanyanGroveRecords.length,
              onOpenAlbum: _openAlbum,
              onSelect: _visitRegion,
            )
          : _buildEntrance(wide),
    _GrovePage.map => _buildForestMap(wide),
    _GrovePage.station => _buildStation(wide),
    _GrovePage.travel => ForestTravelScene(
      key: ValueKey('travel-$_travelFromIndex-$_travelToIndex'),
      fromRecord: _records[_travelFromIndex],
      toRecord: _records[_travelToIndex],
      allRecords: _records,
      exploredIds: _progress.explored,
      languageCode: _lang,
      ambient: _ambient,
      reducedMotion: _reduced,
      wide: wide,
      onArrive: () => _openStation(_travelToIndex),
    ),
    _GrovePage.practice => _buildPractice(wide),
    _GrovePage.match => _buildMatch(wide),
    _GrovePage.sequence => _buildSequence(wide),
    _GrovePage.assessment => _buildAssessment(wide),
    _GrovePage.assessmentResult => _buildAssessmentResult(wide),
    _GrovePage.album => _buildAlbum(wide),
    _GrovePage.complete => _buildComplete(wide),
  };

  // --- A. Playable Living Forest Entrance (Stage A Benchmark) ---
  Widget _buildEntrance(bool wide) {
    final defaultAnchor = wide
        ? const Offset(0.72, 0.34)
        : const Offset(0.50, 0.44);
    final perches = wide
        ? const <Offset>[
            Offset(0.72, 0.34),
            Offset(0.90, 0.50),
            Offset(0.60, 0.46),
            Offset(0.95, 0.30),
          ]
        : const <Offset>[
            Offset(0.50, 0.44),
            Offset(0.11, 0.56),
            Offset(0.89, 0.55),
            Offset(0.05, 0.43), // briefly hides behind foreground leafy spray!
          ];
    final hasProgress = _progress.explored.isNotEmpty;
    final intro = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _t(banyanLanchhanaIntro),
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: grovePaper,
              fontSize: wide ? 15.5 : 16.5,
              height: 1.44,
              shadows: const [Shadow(color: Colors.black87, blurRadius: 10)],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: wide ? null : double.infinity,
            child: GroveButton(
              key: const ValueKey('grove-enter'),
              label: hasProgress
                  ? _t((
                      'Continue grove',
                      'ತೋಪಿನಲ್ಲಿ ಮುಂದುವರಿಯಿರಿ',
                      'उपवन में आगे बढ़ें',
                    ))
                  : _t((
                      'Explore the grove',
                      'ತೋಪನ್ನು ಅನ್ವೇಷಿಸಿ',
                      'उपवन की खोज करें',
                    )),
              primary: true,
              leading: Icons.explore_rounded,
              onPressed: banyanExpansionReview
                  ? () => setState(() => _showRegionMap = true)
                  : () => _openPage(_GrovePage.map),
            ),
          ),
        ],
      ),
    );

    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (!banyanReligiousContentApproved)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: groveInk.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: groveGold.withValues(alpha: 0.42)),
            ),
            child: Text(
              _t(banyanReviewBanner),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: groveGoldBright,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 12),
        groveDisplayHeading(
          context,
          _t(banyanTitle),
          size: wide ? 40 : 42,
          align: wide ? TextAlign.left : TextAlign.center,
          languageCode: _lang,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: wide ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: wide
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            if (!wide)
              const SizedBox(
                width: 24,
                child: Divider(color: groveGold, thickness: 1.2),
              ),
            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 0 : 10),
                child: Text(
                  _t(banyanSubtitle),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: groveGoldBright,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    shadows: const [
                      Shadow(color: Colors.black87, blurRadius: 8),
                    ],
                  ),
                ),
              ),
            ),
            if (!wide)
              const SizedBox(
                width: 24,
                child: Divider(color: groveGold, thickness: 1.2),
              ),
          ],
        ),
      ],
    );

    final entranceFlora = wide
        ? const <GroveFloraSpec>[
            GroveFloraSpec(
              id: 'ent_marigold_right',
              anchor: Offset(0.94, 0.56),
              kind: GroveFloraKind.yellowMarigold,
              scale: 0.80,
              foreground: true,
              isPerch: true,
            ),
            GroveFloraSpec(
              id: 'ent_spray_right',
              anchor: Offset(0.96, 0.30),
              kind: GroveFloraKind.leafySpray,
              scale: 0.90,
              foreground: true,
              occludesButterfly: true,
            ),
          ]
        : const <GroveFloraSpec>[
            GroveFloraSpec(
              id: 'ent_hibiscus_left',
              anchor: Offset(0.06, 0.62),
              kind: GroveFloraKind.pinkHibiscus,
              scale: 0.84,
              foreground: true,
              isPerch: true,
            ),
            GroveFloraSpec(
              id: 'ent_marigold_right',
              anchor: Offset(0.94, 0.61),
              kind: GroveFloraKind.yellowMarigold,
              scale: 0.84,
              foreground: true,
              isPerch: true,
            ),
            GroveFloraSpec(
              id: 'ent_spray_left',
              anchor: Offset(0.05, 0.44),
              kind: GroveFloraKind.leafySpray,
              scale: 0.92,
              foreground: true,
              occludesButterfly: true,
            ),
          ];

    return Stack(
      fit: StackFit.expand,
      children: [
        // Scrollable title & primary CTA sit underneath the mid-band interactive
        // butterfly/flowers so empty transparent scroll space never swallows taps!
        LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              wide ? 32 : 24,
              wide ? 18 : 22,
              wide ? 32 : 24,
              wide ? 22 : 22,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (bounds.maxHeight - 44).clamp(0.0, double.infinity),
              ),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              titleBlock,
                              const SizedBox(height: 18),
                              intro,
                            ],
                          ),
                        ),
                        const Spacer(flex: 4),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [titleBlock, const SizedBox(height: 28), intro],
                    ),
            ),
          ),
        ),
        // Interactive border flowers anchored beside stone pillars (butterfly visits when tapped!)
        InteractiveFloraLayer(
          specs: entranceFlora,
          ambient: _ambient,
          reducedMotion: _reduced,
          foregroundOnly: true,
          flowerLabel: _t(('Garden flower', 'ಹೂವು', 'फूल')),
          foliageLabel: _t(('Foliage', 'ಎಲೆಗಳು', 'पत्तियाँ')),
          onFloraTap: (spec) {
            requestAcceptedSelectionHaptic();
            setState(() => _entrancePlayed = true);
            _entranceButterfly.respondToFlower(spec.anchor);
          },
        ),
        ListenableBuilder(
          listenable: _entranceButterfly,
          builder: (_, _) => ArticulatedButterfly(
            key: const ValueKey('entrance-interactive-butterfly'),
            anchor: _entranceButterfly.interactions == 0
                ? defaultAnchor
                : _entranceButterfly.anchor,
            waypoints: _entranceButterfly.waypoints,
            flutter: _ambient,
            reducedMotion: _reduced,
            behavior: _entranceButterfly.behavior,
            size: wide ? 86 : 76,
            semanticsLabel: _t((
              'Tap the butterfly to watch it visit flowers in the grove',
              'ಹೂವುಗಳ ಮೇಲೆ ಹಾರಾಡುವುದನ್ನು ನೋಡಲು ಚಿಟ್ಟೆಯನ್ನು ಮುಟ್ಟಿ',
              'फूलों पर उड़ती तितली को देखने के लिए उसे छुएँ',
            )),
            onTap: () {
              requestAcceptedSelectionHaptic();
              setState(() => _entrancePlayed = true);
              _entranceButterfly.cyclePerches(perches);
            },
          ),
        ),
        // Foreground occluding leafy spray so the butterfly glides behind leaves & emerges!
        IgnorePointer(
          child: ExcludeSemantics(
            child: InteractiveFloraLayer(
              specs: entranceFlora,
              ambient: _ambient,
              reducedMotion: _reduced,
              occlusionOnly: true,
            ),
          ),
        ),
        if (_showEntranceGuide && !wide)
          Positioned(
            left: 16,
            right: 16,
            top: 235,
            child: Center(
              child: ButterflyHintBubble(
                message: _entrancePlayed
                    ? _t((
                        'Ready? Tap Explore the grove below.',
                        'ಸಿದ್ಧವೇ? ಕೆಳಗಿನ ತೋಪನ್ನು ಅನ್ವೇಷಿಸಿ ಒತ್ತಿ.',
                        'तैयार हैं? नीचे उपवन की खोज करें दबाएँ।',
                      ))
                    : _t((
                        'Tap me or a flower to play!',
                        'ಆಡಲು ನನ್ನನ್ನು ಅಥವಾ ಹೂವನ್ನು ಮುಟ್ಟಿ!',
                        'खेलने के लिए मुझे या फूल को छुएँ!',
                      )),
                dismissLabel: _t(('Dismiss', 'ಮುಚ್ಚಿ', 'बंद करें')),
                onDismiss: () => setState(() => _showEntranceGuide = false),
              ),
            ),
          ),
      ],
    );
  }

  // --- B. Interactive Forest Map (Handcrafted Environmental Landmarks) ---
  Offset _mapAnchor(BanyanGroveRecord r, bool wide, {bool compact = false}) =>
      _region.anchor(r, wide: wide, compact: compact);

  Widget _buildForestMap(bool wide) {
    final nextRec = _progress.nextToExplore ?? _records.first;

    return Column(
      children: [
        Expanded(
          child: _mapListMode
              ? ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                  itemCount: _records.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final rec = _records[i];
                    final explored = _progress.explored.contains(rec.id);
                    return Material(
                      color: groveInk.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(18),
                      child: ListTile(
                        key: ValueKey('grove-list-station-$i'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: groveGold.withValues(
                              alpha: explored ? 0.85 : 0.42,
                            ),
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: SizedBox(
                          width: 48,
                          height: 48,
                          child: explored
                              ? Image.asset(
                                  rec.assetPath,
                                  cacheWidth: 140,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.park_outlined,
                                    color: groveGoldBright,
                                  ),
                                )
                              : CircleAvatar(
                                  backgroundColor: groveTeak,
                                  child: Text(
                                    '${rec.sequence}',
                                    style: const TextStyle(
                                      color: groveGoldBright,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                        ),
                        title: Text(
                          '${rec.sequence}. ${_t(rec.name)}',
                          style: const TextStyle(
                            color: grovePaper,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          explored
                              ? _t(rec.lanchhana)
                              : _t((
                                  'Tap to discover',
                                  'ನೋಡಲು ಮುಟ್ಟಿ',
                                  'खोजने के लिए छुएँ',
                                )),
                          style: const TextStyle(color: groveGoldBright),
                        ),
                        trailing: Icon(
                          explored
                              ? Icons.check_circle_rounded
                              : Icons.chevron_right_rounded,
                          color: groveGoldBright,
                        ),
                        onTap: () => _openStation(i),
                      ),
                    );
                  },
                )
              : LayoutBuilder(
                  builder: (context, bounds) {
                    final compact = !wide && bounds.maxHeight < 410;
                    final canvasH = math.max(
                      bounds.maxHeight,
                      compact ? 290.0 : 320.0,
                    );
                    final canvasSize = Size(bounds.maxWidth, canvasH);
                    final nextAnchor = _mapAnchor(
                      nextRec,
                      wide,
                      compact: compact,
                    );
                    final butterflyPos = wide
                        ? Offset(
                            (nextAnchor.dx + 0.06).clamp(0.08, 0.90),
                            (nextAnchor.dy - 0.14).clamp(0.08, 0.80),
                          )
                        : switch (_records.indexOf(nextRec)) {
                            0 => const Offset(0.49, 0.66),
                            1 => const Offset(0.51, 0.44),
                            2 => const Offset(0.52, 0.30),
                            _ => const Offset(0.48, 0.18),
                          };
                    final mapCanvas = SizedBox(
                      width: bounds.maxWidth,
                      height: canvasH,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Subtle golden winding trail connecting the 4 forest landmarks
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _ForestPathPainter(
                                points: _records.map((r) {
                                  final a = _mapAnchor(
                                    r,
                                    wide,
                                    compact: compact,
                                  );
                                  return Offset(
                                    a.dx * canvasSize.width,
                                    a.dy * canvasSize.height,
                                  );
                                }).toList(),
                                exploredCount: _progress.explored.length,
                              ),
                            ),
                          ),
                          for (var i = 0; i < _records.length; i++)
                            _positionedLandmark(
                              canvasSize,
                              i,
                              nextRec.id == _records[i].id,
                              wide,
                              compact: compact,
                            ),
                          // Rendered visually in front for 2.5D depth, non-blocking
                          // so taps never miss the station landmark right beneath it.
                          ExcludeSemantics(
                            child: ArticulatedButterfly(
                              anchor: butterflyPos,
                              flutter: _ambient,
                              reducedMotion: _reduced,
                              behavior: ButterflyBehavior.guiding,
                              size: 62,
                            ),
                          ),
                        ],
                      ),
                    );
                    return canvasH > bounds.maxHeight + 1
                        ? SingleChildScrollView(child: mapCanvas)
                        : mapCanvas;
                  },
                ),
        ),
        // Floating Liquid Glass activity dock (horizontal scroll on compact/large-text phones so the map stays unobstructed)
        Builder(
          builder: (context) {
            final compactDock =
                MediaQuery.sizeOf(context).height < 640 ||
                MediaQuery.textScalerOf(context).scale(1) > 1.25;
            final dockActions = <Widget>[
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
              if (valueMomentForRegion(_region.id) != null)
                GroveButton(
                  key: const ValueKey('grove-dock-value'),
                  label: _t(switch (valueMomentForRegion(_region.id)!) {
                    GroveValueMomentKind.ahimsa => ('Kindness', 'ದಯೆ', 'दया'),
                    GroveValueMomentKind.patience => (
                      'Patience',
                      'ತಾಳ್ಮೆ',
                      'धैर्य',
                    ),
                    GroveValueMomentKind.compassion => (
                      'Care',
                      'ಕರುಣೆ',
                      'करुणा',
                    ),
                  }),
                  compact: true,
                  leading: Icons.volunteer_activism_outlined,
                  onPressed: () {
                    final kind = valueMomentForRegion(_region.id);
                    if (kind == null) return;
                    showGroveValueMomentSheet(
                      context: context,
                      kind: kind,
                      languageCode: _lang,
                      ambient: _ambient,
                      reducedMotion: _reduced,
                    );
                  },
                ),
              Semantics(
                button: true,
                label: _mapListMode
                    ? _t(('Show map', 'ನಕ್ಷೆ ತೋರಿಸಿ', 'नक्शा दिखाएँ'))
                    : _t(('Show list', 'ಪಟ್ಟಿ ತೋರಿಸಿ', 'सूची दिखाएँ')),
                child: IconButton(
                  key: const ValueKey('grove-map-toggle'),
                  onPressed: () => setState(() => _mapListMode = !_mapListMode),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    _mapListMode
                        ? Icons.map_outlined
                        : Icons.format_list_bulleted_rounded,
                    color: groveGoldBright,
                  ),
                ),
              ),
            ];
            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: GlassSurface.chrome(
                borderRadius: BorderRadius.circular(26),
                fill: Colors.transparent,
                border: Border.all(color: groveGold.withValues(alpha: 0.44)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x5506140c),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
                padding: EdgeInsets.zero,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x7c123020),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!_progress.allExplored)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              _t((
                                'Explore each landmark (${_progress.explored.length}/${_records.length})',
                                'ಪ್ರತಿ ತಾಣವನ್ನು ಅನ್ವೇಷಿಸಿ (${_progress.explored.length}/${_records.length})',
                                'हर पड़ाव की खोज करें (${_progress.explored.length}/${_records.length})',
                              )),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: groveGoldBright,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (compactDock)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (
                                  var i = 0;
                                  i < dockActions.length;
                                  i++
                                ) ...[
                                  if (i > 0) const SizedBox(width: 7),
                                  dockActions[i],
                                ],
                              ],
                            ),
                          )
                        else
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            alignment: WrapAlignment.center,
                            children: dockActions,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _positionedLandmark(
    Size area,
    int index,
    bool recommended,
    bool wide, {
    bool compact = false,
  }) {
    final record = _records[index];
    final anchor = _mapAnchor(record, wide, compact: compact);
    final nodeWidth =
        (area.width *
                (wide
                    ? 0.23
                    : compact
                    ? 0.44
                    : 0.42))
            .clamp(124.0, 184.0)
            .toDouble();
    final minCx = math.min(nodeWidth / 2 + 6, area.width / 2);
    final maxCx = math.max(minCx, area.width - nodeWidth / 2 - 6);
    final cx = (anchor.dx * area.width).clamp(minCx, maxCx).toDouble();
    final minCy = math.min(56.0, area.height / 2);
    final maxCy = math.max(minCy, area.height - 56.0);
    final cy = (anchor.dy * area.height).clamp(minCy, maxCy).toDouble();

    return Positioned(
      left: cx - nodeWidth / 2,
      top: cy - 52,
      child: KeyedSubtree(
        key: ValueKey('grove-station-$index'),
        child: ForestLandmarkNode(
          record: record,
          languageCode: _lang,
          explored: _progress.explored.contains(record.id),
          recalled: _progress.recalledBothWays(record.id),
          recommended: recommended,
          reducedMotion: _reduced,
          width: nodeWidth,
          onTap: () => _openStation(index),
        ),
      ),
    );
  }

  // --- C & D. Four Distinct 2.5D Living Stations + Grounded Animal Reveal ---
  Widget _buildStation(bool wide) {
    final record = _records[_stationIndex];
    final nextRec = _progress.nextToExplore;
    final nextIndex = nextRec != null
        ? _records.indexOf(nextRec)
        : (_stationIndex + 1) % _records.length;
    final hasUnvisited = nextRec != null;

    final info = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (!_stationRevealed) ...[
          Text(
            '${_t(banyanOrdinal(record.sequence))} ${_t(('Tirthankara', 'ತೀರ್ಥಂಕರರು', 'तीर्थंकर'))}',
            style: const TextStyle(
              color: groveGoldBright,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
            ),
          ),
          const SizedBox(height: 4),
          groveDisplayHeading(
            context,
            _t(record.shortName),
            size: wide ? 30 : 32,
            align: wide ? TextAlign.left : TextAlign.center,
            languageCode: _lang,
          ),
          const SizedBox(height: 8),
          Text(
            _t(record.mechanicHint),
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: grovePaper,
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              shadows: const [Shadow(color: Colors.black87, blurRadius: 8)],
            ),
          ),
          const SizedBox(height: 12),
          GroveButton(
            key: const ValueKey('grove-station-hint'),
            label: _t(banyanHintLabel),
            compact: true,
            leading: Icons.lightbulb_outline_rounded,
            onPressed: () =>
                setState(() => _showMechanicHint = !_showMechanicHint),
          ),
          if (_showMechanicHint) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x9a102a1d),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: groveGoldBright.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _t(record.mechanicPrompt),
                textAlign: wide ? TextAlign.left : TextAlign.center,
                style: const TextStyle(
                  color: groveGoldBright,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ] else ...[
          // Lightweight floating learning hierarchy — ZERO brown card slab!
          Text(
            '${_t(banyanOrdinal(record.sequence))} ${_t(('Tirthankara', 'ತೀರ್ಥಂಕರರು', 'तीर्थंकर'))}',
            style: const TextStyle(
              color: groveGoldBright,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
            ),
          ),
          const SizedBox(height: 2),
          groveDisplayHeading(
            context,
            _t(record.name),
            size: wide ? 27 : 28,
            align: wide ? TextAlign.left : TextAlign.center,
            languageCode: _lang,
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xa8123121),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: groveGoldBright.withValues(alpha: 0.72),
              ),
            ),
            child: Text(
              '${_t(('Lanchhana', 'ಲಾಂಛನ', 'लांछन'))} — ${_t(record.lanchhana)}',
              style: const TextStyle(
                color: groveGoldBright,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _t(record.sentence),
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: grovePaper,
              fontSize: wide ? 15.5 : 16.5,
              height: 1.44,
              fontWeight: FontWeight.w500,
              shadows: const [Shadow(color: Colors.black87, blurRadius: 10)],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _t(banyanAidDisclaimer),
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: const TextStyle(
              color: Color(0xffefe5cb),
              fontSize: 12,
              fontStyle: FontStyle.italic,
              shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: wide ? WrapAlignment.start : WrapAlignment.center,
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
                    ? _t((
                        'Fly to ${_t(nextRec.shortName)}',
                        '${_t(nextRec.shortName)} ಕಡೆಗೆ',
                        '${_t(nextRec.shortName)} की ओर',
                      ))
                    : (_progress.canMatch
                          ? _t(('Weave & match', 'ಜೋಡಿಸಿ ಆಡಿ', 'मिलान खेलें'))
                          : _t(('Back to Grove', 'ತೋಪಿಗೆ ಮರಳಿ', 'उपवन लौटें'))),
                primary: true,
                leading: hasUnvisited
                    ? Icons.arrow_forward_rounded
                    : Icons.gesture_rounded,
                onPressed: hasUnvisited
                    ? () => _travelToStation(nextIndex)
                    : (_progress.canMatch
                          ? () => _openPage(_GrovePage.match)
                          : () => _openPage(_GrovePage.map)),
              ),
            ],
          ),
        ],
      ],
    );

    return InteractiveStationViewport(
      record: record,
      languageCode: _lang,
      revealed: _stationRevealed,
      spotlight: _spotlight,
      reducedMotion: _reduced,
      ambient: _ambient,
      wide: wide,
      onRevealed: _onStationRevealed,
      onToggleSpotlight: () => setState(() => _spotlight = !_spotlight),
      lowerContent: info,
    );
  }

  // --- E. "Forest Spotter" Guided Practice (Taught-only, Non-Quiz Feel) ---
  Widget _buildPractice(bool wide) {
    final q = _practiceQuestion;
    if (q == null) return const SizedBox.shrink();
    final target = _records.firstWhere((r) => r.id == q.recordId);
    final isForward = q.direction == GroveRecallDirection.forward;

    return GroveFlowViewport(
      maxWidth: wide ? 760 : 540,
      body: (context, viewport) => Column(
        children: [
          // Sleek translucent botanical emerald prompt sign (NO heavy brown box!)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xa8123121),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: groveGoldBright.withValues(alpha: 0.58),
                width: 1.3,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4006160d),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isForward
                      ? _t((
                          'Find the Lanchhana of',
                          'ಇವರ ಲಾಂಛನವನ್ನು ಹುಡುಕಿ',
                          'इनका लांछन ढूँढें',
                        ))
                      : _t((
                          'Who has this Lanchhana?',
                          'ಈ ಲಾಂಛನ ಯಾರದು?',
                          'यह लांछन किसका है?',
                        )),
                  style: const TextStyle(
                    color: groveGoldBright,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (isForward) ...[
                  const SizedBox(height: 2),
                  groveDisplayHeading(
                    context,
                    _t(target.name),
                    size: 26,
                    languageCode: _lang,
                  ),
                ],
              ],
            ),
          ),
          if (!isForward) ...[
            const SizedBox(height: 12),
            AnimalStudyFrame(
              record: target,
              languageCode: _lang,
              maxHeight: 205,
              showSpotlight: _practiceUsedHint,
            ),
          ],
          const SizedBox(height: 14),
          // Open sunlit animal clearings / carved wooden stepping plaques
          Wrap(
            spacing: wide ? 18 : 12,
            runSpacing: wide ? 14 : 12,
            alignment: WrapAlignment.center,
            children: [
              for (final cid in q.choices)
                _buildSpotterChoice(
                  _records.firstWhere((r) => r.id == cid),
                  isForward,
                  math.min(158.0, (viewport.maxWidth - (wide ? 18 : 12)) / 2),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_practiceCorrect != null)
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _practiceCorrect! ? groveGoldBright : groveAmber,
                    width: 1.6,
                  ),
                ),
                child: Text(
                  _practiceCorrect!
                      ? _t(target.sentence)
                      : _t(target.featureHint),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: grovePaper,
                    fontSize: 15.5,
                    height: 1.42,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
      footer: Wrap(
        spacing: 12,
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                _t(target.featureHint),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: groveGoldBright,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (_practiceCorrect == true)
            GroveButton(
              key: const ValueKey('grove-practice-next'),
              label: _t(('Next spotter', 'ಮುಂದಿನದು', 'अगला')),
              primary: true,
              leading: Icons.arrow_forward_rounded,
              onPressed: _nextPractice,
            ),
        ],
      ),
    );
  }

  Widget _buildSpotterChoice(
    BanyanGroveRecord rec,
    bool showAnimal,
    double width,
  ) {
    final isSelected = _practiceChoice == rec.id;
    final isRight = isSelected && _practiceCorrect == true;
    final isWrong = isSelected && _practiceCorrect == false;

    if (showAnimal) {
      // Unboxed sunlit woodland clearing — NOT a flat beige rectangle!
      return Semantics(
        button: true,
        label: _t(rec.lanchhana),
        child: DiscoveryRipple(
          active: isRight,
          reducedMotion: _reduced,
          child: GestureDetector(
            key: ValueKey('practice-choice-${rec.id}'),
            onTap: () => _answerPractice(rec.id),
            child: AnimatedScale(
              scale: isRight ? 1.07 : (isWrong ? 0.96 : 1.0),
              duration: _reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: SizedBox(
                width: width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 122,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xfffffaee).withValues(alpha: 0.80),
                            const Color(0xfff1e2bc).withValues(alpha: 0.36),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.58, 0.98],
                        ),
                        border: isSelected
                            ? Border.all(
                                color: isRight ? groveGoldBright : groveAmber,
                                width: 3,
                              )
                            : null,
                      ),
                      child: Image.asset(
                        rec.assetPath,
                        cacheWidth: 360,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.park_outlined, color: groveTeak),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: groveInk.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isRight
                              ? groveGoldBright
                              : isWrong
                              ? groveAmber
                              : groveGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _t(rec.lanchhana),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: grovePaper,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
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

    // Carved teak wooden nameplate for reverse recall
    return SizedBox(
      width: 176,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('practice-choice-${rec.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => _answerPractice(rec.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isRight
                    ? const [Color(0xd6255a41), Color(0xc8173c2b)]
                    : isWrong
                    ? const [Color(0xd05c4324), Color(0xc4422f18)]
                    : const [Color(0xaa133223), Color(0x9a0e241a)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isRight
                    ? groveGoldBright
                    : isWrong
                    ? groveAmber
                    : groveGold.withValues(alpha: 0.55),
                width: isSelected ? 2.6 : 1.3,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              _t(rec.shortName),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: grovePaper,
                fontWeight: FontWeight.w700,
                fontSize: 15.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- F. "Weave the Grove" Animated Matching Puzzle ---
  Widget _buildMatch(bool wide) {
    final taught = _records
        .where((r) => _progress.explored.contains(r.id))
        .toList();
    final standardText = MediaQuery.textScalerOf(context).scale(1) <= 1.25;
    final instructions = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x9a112d1e),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: grovePaper.withValues(alpha: 0.24)),
      ),
      child: Text(
        _t((
          'Weave a thread from left to right to match each pair.',
          'ಪ್ರತಿ ಜೋಡಿಯನ್ನು ಎಡದಿಂದ ಬಲಕ್ಕೆ ದಾರದಿಂದ ಜೋಡಿಸಿ.',
          'हर जोड़ी को बाएँ से दाएँ धागे से जोड़ें।',
        )),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: grovePaper,
          fontSize: 15,
          height: 1.35,
        ),
      ),
    );
    final back = GroveButton(
      label: _t(('Back to Grove', 'ತೋಪಿಗೆ ಮರಳಿ', 'उपवन लौटें')),
      leading: Icons.map_outlined,
      onPressed: () => _openPage(_GrovePage.map),
    );
    Widget board(double rowBudget) => GroveIllustrationMatchBoard(
      records: taught,
      rowBudget: standardText ? rowBudget : null,
      session: _matchSession,
      reverseSelectedPrompt: _t((
        'Connect this emblem to its Tirthankara name.',
        'ಈ ಲಾಂಛನವನ್ನು ಅದರ ತೀರ್ಥಂಕರರ ಹೆಸರಿಗೆ ಜೋಡಿಸಿ.',
        'इस लांछन को उसके तीर्थंकर के नाम से जोड़ें।',
      )),
      languageCode: _lang,
      reducedMotion: _reduced,
      selectedPrompt: _t((
        'Now tap or drag to the matching picture.',
        'ಈಗ ಸರಿಯಾದ ಲಾಂಛನದ ಚಿತ್ರವನ್ನು ಮುಟ್ಟಿ ಅಥವಾ ಎಳೆಯಿರಿ.',
        'अब सही लांछन के चित्र तक ले जाएँ या छुएँ।',
      )),
      matchedPrompt: _t((
        'Thread woven!',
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
        _mutate(() => _progress.recordMatchAttempt(nameId, pictureId, correct));
      },
      onAllMatched: () => requestAcceptedLightHaptic(),
    );

    return GroveFlowViewport(
      maxWidth: wide ? 900 : 540,
      footer: wide ? null : back,
      body: (_, viewport) {
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 3, child: board(viewport.maxHeight - 122)),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [instructions, const SizedBox(height: 12), back],
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            instructions,
            const SizedBox(height: 8),
            board(viewport.maxHeight - 218),
          ],
        );
      },
    );
  }

  // --- G. Sequence Trail ---
  Offset _sequenceAnchor(
    BanyanGroveRecord r,
    bool wide, {
    bool compact = false,
  }) => _region.anchor(r, wide: wide, compact: compact, trail: true);

  Widget _buildSequence(bool wide) {
    final done = _sequenceStep >= _records.length;
    final currentRec = done ? _records.last : _records[_sequenceStep];

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final compact = !wide && bounds.maxHeight < 280;
              final canvasH = math.max(
                bounds.maxHeight,
                compact ? 230.0 : 250.0,
              );
              final canvasSize = Size(bounds.maxWidth, canvasH);
              final curAnchor = _sequenceAnchor(
                currentRec,
                wide,
                compact: compact,
              );
              final butterflyAnchor = Offset(
                (curAnchor.dx + (wide ? 0.05 : 0.12)).clamp(0.08, 0.90),
                (curAnchor.dy - (wide ? 0.15 : 0.09)).clamp(0.08, 0.80),
              );
              final trailCanvas = SizedBox(
                width: bounds.maxWidth,
                height: canvasH,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _ForestPathPainter(
                          points: _records.map((r) {
                            final a = _sequenceAnchor(
                              r,
                              wide,
                              compact: compact,
                            );
                            return Offset(
                              a.dx * canvasSize.width,
                              a.dy * canvasSize.height,
                            );
                          }).toList(),
                          exploredCount: _sequenceStep,
                        ),
                      ),
                    ),
                    ArticulatedButterfly(
                      anchor: butterflyAnchor,
                      flutter: _ambient,
                      reducedMotion: _reduced,
                      behavior: ButterflyBehavior.guiding,
                      size: 62,
                    ),
                    for (var i = 0; i < _records.length; i++)
                      _trailWaypost(canvasSize, i, wide, compact: compact),
                  ],
                ),
              );
              return canvasH > bounds.maxHeight + 1
                  ? SingleChildScrollView(child: trailCanvas)
                  : trailCanvas;
            },
          ),
        ),
        // Foreground wooden stepping-stone leaf plaques along the mossy bank
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(26),
            fill: Colors.transparent,
            border: Border.all(color: groveGold.withValues(alpha: 0.45)),
            boxShadow: const [],
            padding: EdgeInsets.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x7e123020),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      done
                          ? _t((
                              'You guided the butterfly from ${_t(banyanOrdinal(_records.first.sequence))} to ${_t(banyanOrdinal(_records.last.sequence))}!',
                              '${_records.first.sequence} ರಿಂದ ${_records.last.sequence} ರ ಕ್ರಮವನ್ನು ಪೂರ್ಣಗೊಳಿಸಿದಿರಿ!',
                              'आपने ${_records.first.sequence} से ${_records.last.sequence} का क्रम पूरा किया!',
                            ))
                          : _t((
                              'Guide the butterfly to the ${_t(banyanOrdinal(currentRec.sequence))} station',
                              '${_t(banyanOrdinal(currentRec.sequence))} ತೀರ್ಥಂಕರರ ತಾಣ ಆರಿಸಿ',
                              '${banyanHindiOrdinalOblique(currentRec.sequence)} तीर्थंकर का पड़ाव चुनें',
                            )),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: groveGoldBright,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    if (_sequenceRetry && !done) ...[
                      const SizedBox(height: 5),
                      Text(
                        _t((
                          'Look for the ${_t(banyanOrdinal(currentRec.sequence))} Lanchhana: ${_t(currentRec.lanchhana)}.',
                          '${_t(banyanOrdinal(currentRec.sequence))} ಲಾಂಛನ: ${_t(currentRec.lanchhana)}.',
                          '${_t(banyanOrdinal(currentRec.sequence))} लांछन: ${_t(currentRec.lanchhana)}।',
                        )),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: grovePaper,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                    if (_sequenceHint && !done) ...[
                      const SizedBox(height: 4),
                      Text(
                        _t(currentRec.featureHint),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: grovePaper, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 10),
                    if (!done) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final record in _region.trailChoices)
                            _buildTrailPlaque(record),
                        ],
                      ),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: () => setState(() => _sequenceHint = true),
                        style: TextButton.styleFrom(
                          foregroundColor: groveGoldBright,
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                        ),
                        label: Text(_t(banyanHintLabel)),
                      ),
                    ] else
                      GroveButton(
                        key: const ValueKey('seq-done-btn'),
                        label: _progress.canAssess
                            ? _t(banyanAssessLabel)
                            : _t((
                                'Back to Grove',
                                'ತೋಪಿಗೆ ಮರಳಿ',
                                'उपवन लौटें',
                              )),
                        primary: true,
                        onPressed: _progress.canAssess
                            ? _startAssessment
                            : () => _openPage(_GrovePage.map),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrailPlaque(BanyanGroveRecord rec) {
    final used = _sequenceStep > _records.indexOf(rec);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: ValueKey('seq-choice-${rec.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: used ? null : () => _pickSequence(rec),
        child: Opacity(
          opacity: used ? 0.40 : 1.0,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xb0133424),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: groveGoldBright.withValues(alpha: used ? 0.25 : 0.62),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: Image.asset(
                    rec.assetPath,
                    cacheWidth: 96,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.park_outlined,
                      size: 18,
                      color: groveGoldBright,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    _t(rec.shortName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: grovePaper,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _trailWaypost(
    Size area,
    int index,
    bool wide, {
    bool compact = false,
  }) {
    final rec = _records[index];
    final placed = index < _sequenceStep;
    final active = index == _sequenceStep;
    final anchor = _sequenceAnchor(rec, wide, compact: compact);
    final minX = math.min(64.0, area.width / 2);
    final maxX = math.max(minX, area.width - 64.0);
    final x = (anchor.dx * area.width).clamp(minX, maxX).toDouble();
    final minY = math.min(42.0, area.height / 2);
    final maxY = math.max(minY, area.height - 46.0);
    final y = (anchor.dy * area.height).clamp(minY, maxY).toDouble();

    return Positioned(
      left: x - 64,
      top: y - 40,
      width: 128,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: placed ? null : () => _pickSequence(rec),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: placed
                    ? const RadialGradient(
                        colors: [Color(0xfffffaed), Color(0xffe7d5a8)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xc8173c2a), Color(0xb80e251a)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                border: Border.all(
                  color: active || placed
                      ? groveGoldBright
                      : grovePaper.withValues(alpha: 0.55),
                  width: active ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: active
                        ? const Color(0x99ffe08c)
                        : const Color(0x6606150c),
                    blurRadius: active ? 18 : 10,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: placed
                  ? Padding(
                      padding: const EdgeInsets.all(6),
                      child: Image.asset(
                        rec.assetPath,
                        cacheWidth: 160,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.park_outlined, color: groveTeak),
                      ),
                    )
                  : Text(
                      '${rec.sequence}',
                      style: TextStyle(
                        color: active ? groveGoldBright : grovePaper,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
            ),
            if (placed) ...[
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: groveInk.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: groveGold.withValues(alpha: 0.65)),
                ),
                child: Text(
                  _t(rec.shortName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: grovePaper,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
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

    return GroveFlowViewport(
      maxWidth: wide ? 720 : 540,
      body: (context, viewport) => Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x9c113020),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: groveGoldBright.withValues(alpha: 0.35),
              ),
            ),
            child: _assessment.length > 10
                ? Text(
                    '${_assessmentIndex + 1} / ${_assessment.length}',
                    style: const TextStyle(color: grovePaper),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < _assessment.length; i++)
                        Container(
                          width: i == _assessmentIndex ? 20 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: _assessmentSelections.containsKey(i)
                                ? groveGoldBright
                                : grovePaper.withValues(alpha: 0.35),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xe6103223),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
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
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: grovePaper,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (isForward)
            groveDisplayHeading(
              context,
              _t(target.name),
              size: 28,
              languageCode: _lang,
            )
          else
            AnimalStudyFrame(
              record: target,
              languageCode: _lang,
              maxHeight: 195,
            ),
          const SizedBox(height: 14),
          // Strictly neutral selection state until final submission!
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
                  math.min(
                    isForward ? 156.0 : 174.0,
                    (viewport.maxWidth - 12) / 2,
                  ),
                ),
            ],
          ),
        ],
      ),
      footer: Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          GroveButton(
            label: _t(banyanBackLabel),
            compact: true,
            onPressed: _assessmentIndex > 0
                ? () => setState(() => _assessmentIndex--)
                : null,
          ),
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
              label: _t(('Submit check', 'ಸಲ್ಲಿಸಿ', 'जाँच पूरी करें')),
              primary: allAnswered,
              onPressed: allAnswered ? _submitAssessment : null,
            ),
        ],
      ),
    );
  }

  Widget _buildNeutralAssessmentChoice(
    BanyanGroveRecord rec,
    bool showAnimal,
    bool selected,
    double width,
  ) {
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: ValueKey('assess-choice-${rec.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            requestAcceptedSelectionHaptic();
            setState(() => _assessmentSelections[_assessmentIndex] = rec.id);
          },
          child: Container(
            constraints: BoxConstraints(minHeight: showAnimal ? 124 : 60),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: showAnimal
                  ? RadialGradient(
                      colors: selected
                          ? const [Color(0xfffffaeb), Color(0xffe7d29d)]
                          : const [Color(0xe6fffbf0), Color(0xc8f0e2be)],
                    )
                  : LinearGradient(
                      colors: selected
                          ? const [Color(0xd82b6e4d), Color(0xcc1a4832)]
                          : const [Color(0xb0123322), Color(0xa00d261a)],
                    ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: selected
                    ? groveGoldBright
                    : grovePaper.withValues(alpha: 0.36),
                width: selected ? 2.6 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected
                      ? const Color(0x66ffe08c)
                      : const Color(0x3606150c),
                  blurRadius: selected ? 14 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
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
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.park_outlined, color: groveTeak),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _t(rec.lanchhana),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: groveInk,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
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

  Widget _buildAssessmentResult(bool wide) {
    final toRevise = _records
        .where((r) => !_progress.recalledBothWays(r.id))
        .toList();
    return GroveFlowViewport(
      maxWidth: wide ? 720 : 540,
      body: (context, viewport) => Column(
        children: [
          groveDisplayHeading(
            context,
            _t(('Recall Summary', 'ನೆನಪು ಸಾರಾಂಶ', 'याद सारांश')),
            size: 30,
            languageCode: _lang,
          ),
          const SizedBox(height: 14),
          GlassSurface.chrome(
            borderRadius: BorderRadius.circular(24),
            fill: Colors.transparent,
            border: Border.all(color: groveGold.withValues(alpha: 0.55)),
            padding: EdgeInsets.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xb0123020),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _summaryRow(
                      _t((
                        'Stations explored',
                        'ನೋಡಿದ ತಾಣಗಳು',
                        'देखे गए पड़ाव',
                      )),
                      '${_progress.explored.length} / ${_records.length}',
                    ),
                    const SizedBox(height: 10),
                    _summaryRow(
                      _t((
                        'Questions recalled',
                        'ನೆನಪಿದ್ದ ಪ್ರಶ್ನೆಗಳು',
                        'सही याद उत्तर',
                      )),
                      '$_assessmentCorrectCount / ${_assessment.length}',
                    ),
                    const SizedBox(height: 10),
                    _summaryRow(
                      _t((
                        'Both-way recall',
                        'ಎರಡೂ ದಿಕ್ಕಿನಲ್ಲಿ ನೆನಪು',
                        'दोनों दिशाओं में याद',
                      )),
                      '$_assessmentIndependentPairs / ${_records.length}',
                    ),
                    const SizedBox(height: 10),
                    _summaryRow(
                      _t(('Sequence trail', 'ಕ್ರಮದ ಹಾದಿ', 'क्रम राह')),
                      _progress.sequenceCompleted
                          ? _t(('Completed', 'ಪೂರ್ಣ', 'पूर्ण'))
                          : _t(('Open', 'ಬಾಕಿ', 'शेष')),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (toRevise.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: BoxDecoration(
                color: const Color(0xab113020),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: groveGoldBright.withValues(alpha: 0.38),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    _t((
                      'Worth revisiting:',
                      'ಮತ್ತೆ ನೋಡಲು ಉಪಯುಕ್ತ:',
                      'इन्हें फिर से देखें:',
                    )),
                    style: const TextStyle(
                      color: groveGoldBright,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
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
              ),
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
    );
  }

  Widget _summaryRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(
        child: Text(
          label,
          style: const TextStyle(color: grovePaper, fontSize: 15),
        ),
      ),
      const SizedBox(width: 12),
      Text(
        value,
        style: const TextStyle(
          color: groveGoldBright,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    ],
  );

  // --- I. Premium Illustrated Discovery Book (Full 24 Tirthankaras in Expansion!) ---
  Widget _buildAlbum(bool wide) {
    if (!banyanExpansionReview) {
      return GroveDiscoveryBook(
        records: _records,
        discovered: _progress.explored.contains,
        recalled: _progress.recalledBothWays,
        languageCode: _lang,
        initialIndex: _albumIndex,
        wide: wide,
        reducedMotion: _reduced,
        headingBuilder: (text, {double size = 26, Color color = groveInk}) =>
            groveDisplayHeading(
              context,
              text,
              size: size,
              color: color,
              languageCode: _lang,
            ),
        onRevisitStation: _openStation,
        revisitLabel: _t(('Visit station', 'ತಾಣ ನೋಡಿ', 'पड़ाव देखें')),
        onPageChanged: (index) => setState(() => _albumIndex = index),
      );
    }
    return CompleteForestAlbumBook(
      entries: allTwentyFourAlbumEntries,
      languageCode: _lang,
      exploredIds: {..._allExploredIds, ..._progress.explored},
      recalledIds: {
        ..._allRecalledIds,
        for (final rec in _records)
          if (_progress.recalledBothWays(rec.id)) rec.id,
      },
      regionCounts: _regionCounts,
      initialRegionId: _region.id,
      initialEntryId: _albumEntryId,
      wide: wide,
      reducedMotion: _reduced,
      headingBuilder: (text, {double size = 22, Color color = groveInk}) =>
          groveDisplayHeading(
            context,
            text,
            size: size,
            color: color,
            languageCode: _lang,
          ),
      onVisitEntry: (entry) {
        if (entry.regionId == _region.id && entry.record != null) {
          final idx = _records.indexWhere((r) => r.id == entry.id);
          if (idx >= 0) _openStation(idx);
        } else {
          unawaited(_visitRegion(entry.regionId));
        }
      },
    );
  }

  // --- J. Peaceful Blooming Sunlit Completion ---
  Widget _buildComplete(bool wide) {
    return Stack(
      fit: StackFit.expand,
      children: [
        InteractiveFloraLayer(
          specs: const <GroveFloraSpec>[
            GroveFloraSpec(
              id: 'cmp_jasmine_l',
              anchor: Offset(0.08, 0.94),
              kind: GroveFloraKind.whiteJasmine,
              scale: 0.88,
              foreground: true,
            ),
            GroveFloraSpec(
              id: 'cmp_marigold_r',
              anchor: Offset(0.92, 0.94),
              kind: GroveFloraKind.yellowMarigold,
              scale: 0.88,
              foreground: true,
            ),
          ],
          ambient: _ambient,
          reducedMotion: _reduced,
          foregroundOnly: true,
        ),
        ArticulatedButterfly(
          anchor: const Offset(0.50, 0.16),
          flutter: _ambient,
          reducedMotion: _reduced,
          behavior: ButterflyBehavior.resting,
          size: 78,
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 76, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: BoxDecoration(
                  color: const Color(0xbc102e1f),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: groveGoldBright.withValues(alpha: 0.56),
                    width: 1.4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x5506150c),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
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
                      languageCode: _lang,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _t((
                        'You explored ${_progress.explored.length} of ${_records.length} stations and recalled ${_progress.recalledCount} of ${_records.length} associations both ways.',
                        'ನೀವು ${_records.length} ರಲ್ಲಿ ${_progress.explored.length} ತಾಣಗಳನ್ನು ನೋಡಿ, ${_progress.recalledCount} ಸಂಬಂಧಗಳನ್ನು ಎರಡೂ ದಿಕ್ಕಿನಲ್ಲಿ ನೆನಪಿಸಿಕೊಂಡಿದ್ದೀರಿ.',
                        'आपने ${_records.length} में से ${_progress.explored.length} पड़ाव देखे और ${_progress.recalledCount} संबंध दोनों दिशाओं में याद किए।',
                      )),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: grovePaper,
                        fontSize: 15.5,
                        height: 1.42,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Compact visual recap of the four discovered ordinary animal emblems
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final r in _records)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xe8fffbf0),
                                  border: Border.all(
                                    color: _progress.recalledBothWays(r.id)
                                        ? groveGoldBright
                                        : grovePaper.withValues(alpha: 0.45),
                                    width: _progress.recalledBothWays(r.id)
                                        ? 2.4
                                        : 1.2,
                                  ),
                                ),
                                child: Image.asset(
                                  r.assetPath,
                                  cacheWidth: 160,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.park_outlined,
                                    color: groveInk,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _t(r.lanchhana),
                                style: const TextStyle(
                                  color: groveGoldBright,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        GroveButton(
                          label: _t((
                            'Revisit stations',
                            'ತಾಣಗಳನ್ನು ಮತ್ತೆ ನೋಡಿ',
                            'पड़ाव फिर देखें',
                          )),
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
                          label: _t((
                            'Practice again',
                            'ಮತ್ತೆ ಅಭ್ಯಾಸ',
                            'फिर अभ्यास',
                          )),
                          leading: Icons.refresh_rounded,
                          onPressed: _progress.canPractice
                              ? _startPractice
                              : null,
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
        ),
      ],
    );
  }
}

class _ForestPathPainter extends CustomPainter {
  const _ForestPathPainter({required this.points, required this.exploredCount});

  final List<Offset> points;
  final int exploredCount;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final shadowPaint = Paint()
      ..color = const Color(0x50110903)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final basePaint = Paint()
      ..color = const Color(0x88e8be76)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final donePaint = Paint()
      ..color = groveGoldBright
      ..strokeWidth = 4.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final mid = Offset(
        (a.dx + b.dx) / 2,
        (a.dy + b.dy) / 2 + (i.isEven ? 20 : -20),
      );
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
      canvas.drawPath(path, shadowPaint);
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
