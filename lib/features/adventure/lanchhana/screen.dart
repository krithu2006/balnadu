import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/parent_service.dart';
import '../../../services/profile_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/request_accepted_haptic.dart';
import '../../../widgets/floating_page_header.dart';
import '../../../widgets/reading_access_gate.dart';
import 'access.dart';
import 'catalog.dart';
import 'progress.dart';
import 'session.dart';

part 'activities.dart';
part 'scenery.dart';

const _ink = Color(0xff193a2f);
const _paper = Color(0xfffff2d5);
const _sand = Color(0xffecd5a7);
const _bronze = Color(0xffa16432);
const _leaf = Color(0xff345746);
const _root = 'assets/adventure/lanchhana/';

const _title = ('Lanchhana Forest', 'ಲಾಂಛನಗಳ ವನ', 'लांछन वन');
const _activityCopy = [
  ('Symbol Hunt', 'ಲಾಂಛನ ಹುಡುಕಾಟ', 'लांछन खोज'),
  ('Find the Pair', 'ಜೋಡಿ ಹುಡುಕಿ', 'जोड़ी मिलाएँ'),
  ('Tirthankara Trail', 'ತೀರ್ಥಂಕರರ ಹಾದಿ', 'तीर्थंकरों की राह'),
  ('Discovery Album', 'ಲಾಂಛನಗಳ ಪುಸ್ತಕ', 'लांछनों की पुस्तक'),
];
const _levels = [
  ('Beginner', 'ಆರಂಭಿಕ', 'शुरुआती'),
  ('Explorer', 'ಅನ್ವೇಷಕ', 'खोजी'),
  ('Advanced', 'ಮುಂದುವರಿದ', 'उन्नत'),
];

class LanchhanaForestScreen extends StatefulWidget {
  const LanchhanaForestScreen({super.key});

  @override
  State<LanchhanaForestScreen> createState() => _ForestState();
}

class _ForestState extends State<LanchhanaForestScreen> {
  final _profiles = Get.find<ProfileService>();
  late final String _owner = _profiles.activeProfileId.value;
  late final bool Function()? _stamp = Get.isRegistered<ParentService>()
      ? Get.find<ParentService>().captureTarget(includeSession: false)
      : null;
  final _random = math.Random();
  ForestProgress? _progress;
  ForestActivity? _activity;
  Lanchhana? _albumEntry;
  bool _list = false;
  bool _pairNames = false;
  bool _writeFailed = false;
  bool _loadFailed = false;

  bool _owns() =>
      _owner.isNotEmpty &&
      _owner == _profiles.activeProfileId.value &&
      _stamp?.call() != false;
  bool get _allowed =>
      _owns() && !quietHoursBlockReading && !reachedDailyReadingLimit;
  String get _language =>
      (Get.locale ?? Localizations.localeOf(context)).languageCode;

  String tr(ForestCopy copy) => forestText(copy, _language);
  String name(Lanchhana item) => tr(item.name);
  String emblem(Lanchhana item) => tr(item.emblem);

  @override
  void initState() {
    super.initState();
    if (lanchhanaReview && _owns()) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || !_owns()) return;
      final progress = ForestProgress(prefs, _owner, _owns);
      await progress.loadLatest();
      if (!mounted || !_owns()) return;
      setState(() {
        _progress = progress;
        _loadFailed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _save() async {
    if (!_allowed) return;
    try {
      final ok = await _progress!.save();
      if (mounted && _owns() && _writeFailed == ok) {
        setState(() => _writeFailed = !ok);
      }
    } catch (_) {
      if (mounted && _owns()) setState(() => _writeFailed = true);
    }
  }

  void _change(VoidCallback change, {bool feedback = false}) {
    if (!_allowed ||
        _progress == null ||
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    setState(change);
    if (feedback) requestAcceptedLightHaptic();
    unawaited(_save());
  }

  void _open(ForestActivity activity, {bool fresh = false}) {
    _change(() {
      _activity = activity;
      _albumEntry = null;
      if (activity == ForestActivity.album) return;
      final progress = _progress!;
      final saved = fresh
          ? null
          : progress.roundFor(activity, progress.difficulty);
      progress.round =
          saved ??
          ForestRound.start(
            activity,
            progress.difficulty,
            _random.nextInt(1 << 31),
          );
    });
  }

  void _back() {
    if (!_owns()) {
      Navigator.of(context).pop();
    } else if (_albumEntry != null) {
      setState(() => _albumEntry = null);
    } else if (_activity != null) {
      setState(() => _activity = null);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _completed(ForestRound round) {
    if (round.complete) {
      _progress!.completed.add(
        '${round.activity.name}.${round.difficulty.name}',
      );
    }
  }

  void _discover(Lanchhana item) => _progress!.explored.add(item.id);

  @override
  Widget build(BuildContext context) {
    if (!lanchhanaReview) return const SizedBox.shrink();
    final activity = _activity;
    final title = tr(activity == null ? _title : _activityCopy[activity.index]);
    return PopScope(
      canPop: activity == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        backgroundColor: _paper,
        body: SafeArea(
          child: Obx(() {
            final owner = _owns();
            final blocked = quietHoursBlockReading || reachedDailyReadingLimit;
            final progress = _progress;
            return FloatingPageOverlay(
              protectScrollUnder: false,
              header: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.24,
                child: FloatingPageHeader(
                  title: title,
                  titleKey: const ValueKey('forest_header'),
                  onBack: _back,
                  backKey: const ValueKey('forest_back'),
                ),
              ),
              child: FloatingPageScrollView(
                key: ValueKey((activity, _albumEntry?.id)),
                underlapOnScroll: true,
                padding: const EdgeInsets.only(top: 10, bottom: 28),
                child: !owner || blocked
                    ? _pad(
                        Text(
                          !owner
                              ? tr((
                                  'Return to Jina Trails to use the current profile.',
                                  'ಈ ಪ್ರೊಫೈಲ್ ಬಳಸಲು ಜಿನರ ಹಾದಿಗಳಿಗೆ ಮರಳಿ.',
                                  'इस प्रोफ़ाइल का उपयोग करने के लिए जिन की राहों पर लौटें।',
                                ))
                              : tr((
                                  'Play is paused by your family settings.',
                                  'ಕುಟುಂಬದ ಸೆಟ್ಟಿಂಗ್‌ಗಳಿಂದ ಆಟ ತಾತ್ಕಾಲಿಕವಾಗಿ ನಿಂತಿದೆ.',
                                  'परिवार की सेटिंग के कारण खेल रुका है।',
                                )),
                        ),
                      )
                    : progress == null
                    ? _pad(
                        _loadFailed
                            ? OutlinedButton(
                                onPressed: _load,
                                child: Text(
                                  tr((
                                    'Try again',
                                    'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ',
                                    'फिर कोशिश करें',
                                  )),
                                ),
                              )
                            : const Center(child: CircularProgressIndicator()),
                      )
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 780),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_writeFailed)
                                _pad(
                                  TextButton(
                                    onPressed: _save,
                                    child: Text(
                                      tr((
                                        'Save progress again',
                                        'ಪ್ರಗತಿಯನ್ನು ಮತ್ತೆ ಉಳಿಸಿ',
                                        'प्रगति फिर से सहेजें',
                                      )),
                                    ),
                                  ),
                                ),
                              if (activity == null)
                                _entrance(progress)
                              else if (activity == ForestActivity.album)
                                _album(progress)
                              else
                                _game(progress.round!),
                            ],
                          ),
                        ),
                      ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: child,
  );

  TextStyle _display(double size, {Color color = _ink}) {
    final base = TextStyle(
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.18,
    );
    return _language == 'en'
        ? AppFonts.serif(base)
        : AppFonts.display(Get.locale, base: base);
  }

  Widget _entrance(ForestProgress progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ForestScene(
          art: 'clearing',
          aspectRatio: 1.48,
          ambient: true,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xed122d23), Color(0x00122d23)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 25, 18, 15),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    tr((
                      'Meet the 24 Tirthankaras through their emblems.',
                      '೨೪ ತೀರ್ಥಂಕರರನ್ನು ಅವರ ಲಾಂಛನಗಳ ಮೂಲಕ ತಿಳಿಯಿರಿ.',
                      '२४ तीर्थंकरों को उनके लांछनों से पहचानें।',
                    )),
                    style: _display(21, color: _paper),
                  ),
                ),
              ),
            ),
          ),
        ),
        _pad(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(('Difficulty', 'ಕಠಿಣತೆಯ ಮಟ್ಟ', 'कठिनाई')),
                style: _display(19),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final level in ForestDifficulty.values)
                    ChoiceChip(
                      key: ValueKey('forest_level_${level.name}'),
                      label: Text(tr(_levels[level.index])),
                      selected: progress.difficulty == level,
                      visualDensity: VisualDensity.standard,
                      onSelected: (_) =>
                          _change(() => progress.difficulty = level),
                    ),
                ],
              ),
              if (progress.unfinished case final round?)
                TextButton.icon(
                  key: const ValueKey('forest_resume'),
                  onPressed: () => _change(() {
                    progress.difficulty = round.difficulty;
                    progress.round = round;
                    _activity = round.activity;
                  }),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    tr(('Resume activity', 'ಆಟ ಮುಂದುವರಿಸಿ', 'खेल जारी रखें')),
                  ),
                ),
            ],
          ),
        ),
        for (final activity in ForestActivity.values) _entranceLink(activity),
      ],
    );
  }

  Widget _entranceLink(ForestActivity activity) {
    const icons = [
      Icons.search_rounded,
      Icons.link_rounded,
      Icons.route_rounded,
      Icons.menu_book_outlined,
    ];
    const descriptions = <ForestCopy>[
      (
        'Look for emblems in the clearing.',
        'ತೆರವಾದ ಜಾಗದಲ್ಲಿ ಲಾಂಛನ ಹುಡುಕಿ.',
        'वन में लांछन ढूँढें।',
      ),
      (
        'Match names with emblems.',
        'ಹೆಸರುಗಳಿಗೆ ಲಾಂಛನ ಜೋಡಿಸಿ.',
        'नामों को लांछनों से मिलाएँ।',
      ),
      (
        'Put names in traditional order.',
        'ಹೆಸರುಗಳನ್ನು ಸಾಂಪ್ರದಾಯಿಕ ಕ್ರಮದಲ್ಲಿ ಜೋಡಿಸಿ.',
        'नामों को पारंपरिक क्रम में रखें।',
      ),
      (
        'Open any of the 24 entries.',
        '೨೪ ಪುಟಗಳಲ್ಲಿ ಯಾವುದನ್ನಾದರೂ ತೆರೆಯಿರಿ.',
        '२४ में से कोई भी पन्ना खोलें।',
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _sand)),
        ),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            key: ValueKey('forest_open_${activity.name}'),
            leading: CircleAvatar(
              backgroundColor: _sand,
              foregroundColor: _ink,
              child: Icon(icons[activity.index]),
            ),
            title: Text(tr(_activityCopy[activity.index]), style: _display(20)),
            subtitle: Text(
              tr(descriptions[activity.index]),
              style: const TextStyle(color: _leaf),
            ),
            trailing: const Icon(Icons.chevron_right, color: _ink),
            onTap: () => _open(activity),
          ),
        ),
      ),
    );
  }

  Widget _game(ForestRound round) {
    if (round.complete) return _finish(round);
    return switch (round.activity) {
      ForestActivity.hunt => _hunt(round),
      ForestActivity.pairs => _pairs(round),
      ForestActivity.trail => _trail(round),
      ForestActivity.album => const SizedBox.shrink(),
    };
  }

  Widget _hint(ForestRound round, String text) => _pad(
    Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          key: const ValueKey('forest_hint'),
          onPressed: () => _change(() => round.hint = !round.hint),
          icon: const Icon(Icons.lightbulb_outline),
          label: Text(
            round.hint
                ? tr(('Hide hint', 'ಸುಳಿವು ಮರೆಮಾಡಿ', 'संकेत छिपाएँ'))
                : tr(('Show hint', 'ಸುಳಿವು ತೋರಿಸಿ', 'संकेत दिखाएँ')),
          ),
        ),
        if (round.hint) Semantics(liveRegion: true, child: Text(text)),
      ],
    ),
  );

  Widget _note(Lanchhana record) =>
      Text('${name(record)} · ${emblem(record)}\n${tr(record.observation)}');

  Widget _action(String id, String label, VoidCallback onPressed) =>
      FilledButton(
        key: ValueKey(id),
        style: FilledButton.styleFrom(
          backgroundColor: _ink,
          foregroundColor: _paper,
          minimumSize: const Size(48, 48),
        ),
        onPressed: onPressed,
        child: Text(label),
      );

  Widget _message(Widget child) => _pad(
    Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xffffe8bd),
          border: Border(left: BorderSide(color: _bronze, width: 3)),
        ),
        child: Padding(padding: const EdgeInsets.all(13), child: child),
      ),
    ),
  );
}
