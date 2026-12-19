import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'access.dart';
import 'connection_board.dart';
import 'learning.dart';

/// Internal fixture journey. It has no religious text or assets and may only
/// be entered in the explicitly enabled adventure review build.
class BanyanFixtureJourney extends StatefulWidget {
  const BanyanFixtureJourney({
    super.key,
    required this.profileId,
    required this.isCurrent,
  });
  final String profileId;
  final bool Function() isCurrent;

  @override
  State<BanyanFixtureJourney> createState() => _BanyanFixtureJourneyState();
}

class _BanyanFixtureJourneyState extends State<BanyanFixtureJourney> {
  final learning = BanyanLearning();
  BanyanLearningStore? store;
  int? station;
  bool revealed = false;
  String page = 'map';
  LearningQuestion? question;
  String? selected;
  bool? answer;
  List<LearningQuestion> recap = [];
  int recapIndex = 0;
  int practiceIndex = 0;
  bool sequenceRetry = false;
  bool loading = true;
  bool saveFailed = false;
  int? _warmedStudyWidth;

  static const labels = ['A', 'B', 'C', 'D'];
  static const icons = [
    Icons.star_outline,
    Icons.circle_outlined,
    Icons.change_history,
    Icons.crop_square,
  ];

  @override
  void initState() {
    super.initState();
    if (banyanFixtureReview && widget.isCurrent()) _load();
  }

  int _sceneWidth(MediaQueryData media) {
    final wide = media.size.width >= 640 && media.size.aspectRatio > 1.12;
    final target =
        math.max(
          media.size.width * (wide ? .59 : 1),
          media.size.height * 941 / 1672,
        ) *
        media.devicePixelRatio;
    return ((target / 96).ceil() * 96).clamp(384, 896);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!banyanFixtureReview || !widget.isCurrent()) return;
    final width = _sceneWidth(MediaQuery.of(context));
    if (_warmedStudyWidth == width) return;
    _warmedStudyWidth = width;
    unawaited(
      precacheImage(
        ResizeImage.resizeIfNeeded(
          width,
          null,
          const AssetImage(
            'assets/adventure/butterfly_trail/fixture-study-bench-v1.png',
          ),
        ),
        context,
        onError: (error, stackTrace) {},
      ),
    );
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || !widget.isCurrent()) return;
    final next = BanyanLearningStore(prefs, widget.profileId, widget.isCurrent);
    await next.load(learning);
    if (!mounted || !next.valid) return;
    setState(() {
      store = next;
      loading = false;
    });
  }

  void change(VoidCallback action) {
    if (!widget.isCurrent() || store == null || !store!.valid) return;
    setState(action);
    _save();
  }

  Future<void> _save() async {
    var ok = false;
    try {
      ok = await store!.save(learning);
    } catch (_) {
      ok = false;
    }
    if (mounted && widget.isCurrent() && store!.valid && saveFailed == ok) {
      setState(() => saveFailed = !ok);
    }
  }

  String tr(String en, String kn, String hi) =>
      switch ((Get.locale ?? Localizations.localeOf(context)).languageCode) {
        'kn' => kn,
        'hi' => hi,
        _ => en,
      };
  String id(int i) => banyanFixtureRecords[i].id;
  String shapeName(int i) => switch (i) {
    0 => tr('Star', 'ನಕ್ಷತ್ರ', 'तारा'),
    1 => tr('Circle', 'ವೃತ್ತ', 'वृत्त'),
    2 => tr('Triangle', 'ತ್ರಿಕೋನ', 'त्रिकोण'),
    _ => tr('Square', 'ಚೌಕ', 'वर्ग'),
  };
  int index(String value) =>
      banyanFixtureRecords.indexWhere((record) => record.id == value);

  void openQuestion({required bool assessment}) {
    change(() {
      page = assessment ? 'assessment' : 'practice';
      if (assessment) {
        recap = learning.recap();
        recapIndex = 0;
        question = recap.isEmpty ? null : recap.first;
      } else {
        practiceIndex = 0;
        question = _practiceQuestion();
      }
      selected = null;
      answer = null;
    });
  }

  LearningQuestion? _practiceQuestion() {
    final taught = banyanFixtureRecords
        .where((r) => learning.taught.contains(r.id))
        .toList();
    if (practiceIndex >= taught.length * 2) return null;
    return learning.question(
      taught[practiceIndex % taught.length].id,
      practiceIndex < taught.length
          ? RecallDirection.forward
          : RecallDirection.reverse,
    );
  }

  void submit() => change(() {
    if (question == null || selected == null || answer != null) return;
    answer = learning.answer(question!, selected!);
  });

  @override
  Widget build(BuildContext context) {
    if (!banyanFixtureReview ||
        !widget.isCurrent() ||
        (store != null && !store!.valid)) {
      return const SizedBox.shrink();
    }
    final media = MediaQuery.of(context);
    final sceneCacheWidth = _sceneWidth(media);
    final studyScene = page == 'practice' || page == 'assessment';
    return Scaffold(
      backgroundColor: const Color(0xff142d23),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            studyScene
                ? 'assets/adventure/butterfly_trail/fixture-study-bench-v1.png'
                : 'assets/adventure/butterfly_trail/clearing.webp',
            key: ValueKey(
              studyScene ? 'grove-study-background' : 'grove-forest-background',
            ),
            fit: BoxFit.cover,
            cacheWidth: sceneCacheWidth,
            excludeFromSemantics: true,
            frameBuilder: (context, child, frame, loadedSynchronously) {
              if (!studyScene || frame != null || loadedSynchronously) {
                return child;
              }
              return Image.asset(
                'assets/adventure/butterfly_trail/clearing.webp',
                fit: BoxFit.cover,
                cacheWidth: sceneCacheWidth,
                excludeFromSemantics: true,
              );
            },
            errorBuilder: (context, error, stackTrace) => studyScene
                ? Image.asset(
                    'assets/adventure/butterfly_trail/clearing.webp',
                    fit: BoxFit.cover,
                    cacheWidth: sceneCacheWidth,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.expand(),
                  )
                : const SizedBox.expand(),
          ),
          ColoredBox(
            color: studyScene
                ? const Color(0x66102018)
                : const Color(0x99102018),
          ),
          SafeArea(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      if (page == 'map') {
                                        Navigator.maybePop(context);
                                      } else {
                                        change(() {
                                          page = 'map';
                                          station = null;
                                        });
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.arrow_back,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      tr(
                                        'Banyan Grove · fixture review',
                                        'ಆಲದ ತೋಪು · ಪರೀಕ್ಷೆ',
                                        'बरगद उपवन · परीक्षण',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 48),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (saveFailed)
                                Text(
                                  tr(
                                    'Progress could not be saved.',
                                    'ಪ್ರಗತಿಯನ್ನು ಉಳಿಸಲಾಗಲಿಲ್ಲ.',
                                    'प्रगति सहेजी नहीं जा सकी।',
                                  ),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 220),
                                transitionBuilder: (child, animation) =>
                                    AnimatedBuilder(
                                      animation: animation,
                                      child: child,
                                      builder: (context, child) =>
                                          ExcludeSemantics(
                                            excluding:
                                                animation.status !=
                                                AnimationStatus.completed,
                                            child: ExcludeFocus(
                                              excluding:
                                                  animation.status !=
                                                  AnimationStatus.completed,
                                              child: IgnorePointer(
                                                ignoring:
                                                    animation.status !=
                                                    AnimationStatus.completed,
                                                child: FadeTransition(
                                                  opacity: animation.drive(
                                                    CurveTween(
                                                      curve: const Interval(
                                                        .5,
                                                        1,
                                                      ),
                                                    ),
                                                  ),
                                                  child: child,
                                                ),
                                              ),
                                            ),
                                          ),
                                    ),
                                child: _content(constraints.maxWidth),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _button(String key, String label, VoidCallback callback) => Padding(
    padding: const EdgeInsets.all(4),
    child: FilledButton(
      key: ValueKey(key),
      onPressed: callback,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xff664522),
        foregroundColor: const Color(0xffffedc7),
        minimumSize: const Size(88, 48),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );

  Widget _choice(LearningQuestion q, String choice, double availableWidth) {
    final item = index(choice);
    final isSelected = selected == choice;
    final isShape = q.direction == RecallDirection.forward;
    final accessibleName = isShape
        ? shapeName(item)
        : '${tr('Station', 'ಸ್ಥಳ', 'स्थान')} ${labels[item]}';
    final tileWidth = ((math.min(availableWidth, 680) - 96) / 2).clamp(
      96.0,
      204.0,
    );
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Semantics(
        label: accessibleName,
        button: true,
        selected: isSelected,
        enabled: answer == null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('grove-choice-$choice'),
            borderRadius: BorderRadius.circular(12),
            onTap: answer == null
                ? () => change(() => selected = choice)
                : null,
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              width: tileWidth,
              height: 112,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isSelected
                      ? const [Color(0xffc79a5b), Color(0xff80532b)]
                      : const [Color(0xff795a36), Color(0xff442e1c)],
                ),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xffffe5a4)
                      : const Color(0xffb88c53),
                  width: isSelected ? 3 : 1.5,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x770d1b12),
                    blurRadius: 5,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ExcludeSemantics(
                child: Center(
                  child: isShape
                      ? Icon(
                          icons[item],
                          size: 62,
                          color: const Color(0xffffedcb),
                        )
                      : Text(
                          labels[item],
                          style: const TextStyle(
                            fontSize: 48,
                            color: Color(0xffffedcb),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(Widget child) => Container(
    key: ValueKey('$page-$station'),
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xe926402f),
      border: Border.all(color: const Color(0xffd4aa69), width: 2),
      borderRadius: BorderRadius.circular(18),
    ),
    child: DefaultTextStyle(
      style: const TextStyle(color: Color(0xfffff2d7), fontSize: 18),
      child: child,
    ),
  );

  Widget _content(double width) {
    if (page == 'map') {
      final guide = banyanFixtureRecords.indexWhere(
        (item) => !learning.taught.contains(item.id),
      );
      return Column(
        key: const ValueKey('grove-map'),
        children: [
          Text(
            tr(
              'Choose a station to open its display.',
              'ಒಂದು ಸ್ಥಳ ಆಯ್ಕೆಮಾಡಿ.',
              'किसी स्थान को चुनें।',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xfffff2d7),
              fontSize: 19,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black, blurRadius: 8)],
            ),
          ),
          SizedBox(
            height: 245,
            child: LayoutBuilder(
              builder: (context, bounds) {
                const points = [
                  Offset(.14, .63),
                  Offset(.37, .29),
                  Offset(.63, .61),
                  Offset(.86, .25),
                ];
                final target = guide < 0 ? 3 : guide;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _PathPainter(points)),
                    ),
                    for (var i = 0; i < 4; i++)
                      Positioned(
                        left: bounds.maxWidth * points[i].dx - 32,
                        top: bounds.maxHeight * points[i].dy - 30,
                        child: Semantics(
                          label:
                              '${tr('Station', 'ಸ್ಥಳ', 'स्थान')} ${labels[i]}',
                          button: true,
                          hint: learning.taught.contains(id(i))
                              ? tr('Visited', 'ನೋಡಲಾಗಿದೆ', 'देखा हुआ')
                              : tr(
                                  'Not yet visited',
                                  'ಇನ್ನೂ ನೋಡಿಲ್ಲ',
                                  'अभी नहीं देखा',
                                ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: ValueKey('grove-station-$i'),
                              onTap: () => change(() {
                                station = i;
                                revealed = false;
                                page = 'station';
                              }),
                              borderRadius: BorderRadius.circular(9),
                              child: ExcludeSemantics(
                                child: Column(
                                  children: [
                                    Container(
                                      width: 64,
                                      height: 56,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xffa77a43),
                                            Color(0xff57391f),
                                          ],
                                        ),
                                        border: Border.all(
                                          color: const Color(0xffedc47e),
                                          width: 2,
                                        ),
                                        borderRadius: BorderRadius.circular(9),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Colors.black54,
                                            blurRadius: 5,
                                            offset: Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        labels[i],
                                        style: const TextStyle(
                                          color: Color(0xfffff1d5),
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 9,
                                      height: 20,
                                      color: const Color(0xff50371f),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    AnimatedPositioned(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 400),
                      left: bounds.maxWidth * points[target].dx - 17,
                      top: bounds.maxHeight * points[target].dy - 66,
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/adventure/butterfly_trail/butterfly.webp',
                          width: 38,
                          height: 38,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              if (learning.taught.length >= 2)
                _button(
                  'grove-practice',
                  tr('Practice', 'ಅಭ್ಯಾಸ', 'अभ्यास'),
                  () => openQuestion(assessment: false),
                ),
              if (learning.taught.length >= 2)
                _button(
                  'grove-match',
                  tr('Connections', 'ಜೋಡಿಸಿ', 'जोड़ें'),
                  () => change(() => page = 'match'),
                ),
              if (learning.allTaught)
                _button(
                  'grove-sequence',
                  tr('Sequence path', 'ಅನುಕ್ರಮದ ಹಾದಿ', 'क्रम की राह'),
                  () => change(() {
                    page = 'sequence';
                    station = 0;
                    sequenceRetry = false;
                  }),
                ),
              if (learning.recapReady)
                _button(
                  'grove-assessment',
                  tr('Review', 'ಪುನರಾವಲೋಕನ', 'दोहराएँ'),
                  () => openQuestion(assessment: true),
                ),
              if (learning.taught.isNotEmpty)
                _button(
                  'grove-album',
                  tr('Discovery album', 'ಅನ್ವೇಷಣೆಯ ಪುಸ್ತಕ', 'खोज की किताब'),
                  () => change(() => page = 'album'),
                ),
            ],
          ),
        ],
      );
    }
    if (page == 'station') {
      final i = station!;
      return _panel(
        Column(
          children: [
            Text('${tr('Station', 'ಸ್ಥಳ', 'स्थान')} ${i + 1}'),
            const SizedBox(height: 18),
            SizedBox(
              height: 220,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final duration = MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 360);
                  void reveal() => change(() {
                    revealed = true;
                    learning.teach(id(i));
                  });
                  return ClipRect(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          icons[i],
                          key: ValueKey('shape-$i'),
                          semanticLabel: revealed ? shapeName(i) : null,
                          color: const Color(0xffffd28e),
                          size: 120,
                        ),
                        if (i.isEven) ...[
                          AnimatedPositioned(
                            duration: duration,
                            left: revealed ? -bounds.maxWidth / 2 : 0,
                            top: 0,
                            bottom: 0,
                            width: bounds.maxWidth / 2,
                            child: Image.asset(
                              'assets/adventure/butterfly_trail/shutter.webp',
                              fit: BoxFit.fill,
                            ),
                          ),
                          AnimatedPositioned(
                            duration: duration,
                            right: revealed ? -bounds.maxWidth / 2 : 0,
                            top: 0,
                            bottom: 0,
                            width: bounds.maxWidth / 2,
                            child: Image.asset(
                              'assets/adventure/butterfly_trail/shutter-right.webp',
                              fit: BoxFit.fill,
                            ),
                          ),
                        ] else
                          AnimatedPositioned(
                            duration: duration,
                            left: revealed ? bounds.maxWidth : 0,
                            top: 0,
                            bottom: 0,
                            width: bounds.maxWidth,
                            child: Image.asset(
                              'assets/adventure/butterfly_trail/screen.webp',
                              fit: BoxFit.fill,
                            ),
                          ),
                        if (!revealed)
                          Positioned.fill(
                            child: Semantics(
                              button: true,
                              label: i.isEven
                                  ? tr(
                                      'Open the shutter',
                                      'ಕವಾಟ ತೆರೆಯಿರಿ',
                                      'पट खोलें',
                                    )
                                  : tr(
                                      'Slide the screen',
                                      'ಪರದೆ ಸರಿಸಿ',
                                      'परदा सरकाएँ',
                                    ),
                              child: GestureDetector(
                                key: const ValueKey('grove-reveal'),
                                behavior: HitTestBehavior.opaque,
                                onTap: reveal,
                                onHorizontalDragEnd: (_) => reveal(),
                                child: Center(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: const Color(0xdd142d23),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Text(
                                        i.isEven
                                            ? tr('Open', 'ತೆರೆಯಿರಿ', 'खोलें')
                                            : tr('Slide', 'ಸರಿಸಿ', 'सरकाएँ'),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (revealed) ...[
              Text('${tr('Fixture', 'ಮಾದರಿ', 'नमूना')} ${labels[i]}'),
              _button(
                'grove-observe',
                tr('Look closer', 'ಹತ್ತಿರದಿಂದ ನೋಡಿ', 'पास से देखें'),
                () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    content: Icon(
                      icons[i],
                      semanticLabel: shapeName(i),
                      size: 170,
                      color: const Color(0xff795a31),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(tr('Close', 'ಮುಚ್ಚಿ', 'बंद करें')),
                      ),
                    ],
                  ),
                ),
              ),
              _button(
                'grove-return',
                tr('Return to the path', 'ಹಾದಿಗೆ ಮರಳಿ', 'राह पर लौटें'),
                () => change(() {
                  page = 'map';
                  station = null;
                }),
              ),
            ],
          ],
        ),
      );
    }
    if (page == 'match') {
      return _panel(
        GroveConnectionBoard(
          pairs: [
            for (var i = 0; i < 4; i++)
              if (learning.taught.contains(id(i)))
                GrovePair(
                  id: id(i),
                  name: labels[i],
                  picture: ['★', '●', '▲', '■'][i],
                ),
          ],
          onAttempt: (name, picture, correct) => change(() {
            learning.answer(
              LearningQuestion(
                name,
                RecallDirection.forward,
                learning.taught.toList(),
              ),
              picture,
            );
          }),
          selectedMessage: tr(
            'Choose its partner',
            'ಜೋಡಿ ಆಯ್ಕೆಮಾಡಿ',
            'जोड़ी चुनें',
          ),
          correctMessage: tr('Connected', 'ಜೋಡಿಸಲಾಗಿದೆ', 'जुड़ गया'),
          retryMessage: tr(
            'Try again',
            'ಮತ್ತೊಮ್ಮೆ ಪ್ರಯತ್ನಿಸಿ',
            'फिर कोशिश करें',
          ),
          undoLabel: tr('Undo', 'ಹಿಂದಕ್ಕೆ', 'वापस'),
          matchedDescription: (name, picture) => '$name — $picture',
        ),
      );
    }
    if (page == 'album') {
      return _panel(
        Column(
          children: [
            Text(
              tr(
                'Your visited stations',
                'ನೀವು ನೋಡಿದ ಸ್ಥಳಗಳು',
                'देखे हुए स्थान',
              ),
            ),
            Wrap(
              children: [
                for (var i = 0; i < 4; i++)
                  if (learning.taught.contains(id(i)))
                    _button(
                      'grove-album-$i',
                      labels[i],
                      () => change(() {
                        station = i;
                        revealed = true;
                        page = 'station';
                      }),
                    ),
              ],
            ),
          ],
        ),
      );
    }
    if (page == 'sequence') {
      final i = station!;
      return _panel(
        Column(
          children: [
            Text(
              i == 3
                  ? tr('Path complete', 'ಹಾದಿ ಪೂರ್ಣ', 'राह पूरी')
                  : '${tr('Choose the next station after', 'ಮುಂದಿನ ಸ್ಥಳ ಆಯ್ಕೆಮಾಡಿ', 'अगला स्थान चुनें')} ${labels[i]}',
            ),
            SizedBox(
              height: 300,
              child: LayoutBuilder(
                builder: (context, box) {
                  const points = [
                    Offset(.16, .80),
                    Offset(.79, .65),
                    Offset(.23, .38),
                    Offset(.77, .17),
                  ];
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _PathPainter(points)),
                      ),
                      for (var j = 0; j < points.length; j++)
                        Positioned(
                          left: box.maxWidth * points[j].dx - 28,
                          top: box.maxHeight * points[j].dy - 28,
                          child: Material(
                            color: const Color(0xff795a31),
                            shape: const CircleBorder(),
                            child: InkWell(
                              key: ValueKey('grove-next-$j'),
                              customBorder: const CircleBorder(),
                              onTap: i == 3
                                  ? null
                                  : () => change(() {
                                      sequenceRetry =
                                          learning.nextInSequence(id(i)) !=
                                          id(j);
                                      if (!sequenceRetry) station = j;
                                    }),
                              child: SizedBox(
                                width: 56,
                                height: 56,
                                child: Center(
                                  child: Text(
                                    labels[j],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      AnimatedPositioned(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 360),
                        left: box.maxWidth * points[i].dx - 18,
                        top: box.maxHeight * points[i].dy - 70,
                        child: IgnorePointer(
                          child: Image.asset(
                            'assets/adventure/butterfly_trail/butterfly.webp',
                            width: 38,
                            height: 38,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (sequenceRetry)
              Text(
                tr(
                  'Try the next stop',
                  'ಮುಂದಿನ ಸ್ಥಳ ಹುಡುಕಿ',
                  'अगला पड़ाव खोजें',
                ),
              ),
          ],
        ),
      );
    }
    final q = question;
    if (q == null) {
      return _panel(
        Column(
          children: [
            Text(tr('Review complete', 'ಪುನರಾವಲೋಕನ ಪೂರ್ಣ', 'दोहराना पूरा')),
            if (learning.revision.isNotEmpty)
              Text(
                tr(
                  'Revisit these stations',
                  'ಈ ಸ್ಥಳಗಳನ್ನು ಮತ್ತೆ ನೋಡಿ',
                  'इन स्थानों को फिर देखें',
                ),
              ),
            Wrap(
              children: [
                for (var i = 0; i < 4; i++)
                  if (learning.revision.contains(id(i)))
                    _button(
                      'grove-revision-$i',
                      labels[i],
                      () => change(() {
                        station = i;
                        revealed = true;
                        page = 'station';
                      }),
                    ),
              ],
            ),
          ],
        ),
      );
    }
    return Container(
      key: ValueKey('grove-question-${q.recordId}-${q.direction.name}'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Color(0xfffff3d9),
          fontSize: 18,
          fontWeight: FontWeight.w600,
          shadows: [
            Shadow(color: Colors.black, blurRadius: 6),
            Shadow(color: Colors.black, blurRadius: 2),
          ],
        ),
        child: Column(
          children: [
            SizedBox(
              height: math.min(MediaQuery.sizeOf(context).height * .12, 120),
            ),
            Text(
              page == 'assessment'
                  ? tr('Review', 'ಪುನರಾವಲೋಕನ', 'दोहराएँ')
                  : tr('Practice', 'ಅಭ್ಯಾಸ', 'अभ्यास'),
            ),
            if (q.direction == RecallDirection.forward)
              Text(
                labels[index(q.recordId)],
                key: const ValueKey('grove-prompt-name'),
              )
            else
              Icon(
                icons[index(q.recordId)],
                key: const ValueKey('grove-prompt-picture'),
                semanticLabel: shapeName(index(q.recordId)),
                color: const Color(0xffffd28e),
                size: 80,
              ),
            Text(
              q.direction == RecallDirection.forward
                  ? tr('Choose its shape', 'ಆಕಾರ ಆಯ್ಕೆಮಾಡಿ', 'आकृति चुनें')
                  : tr('Choose its station', 'ಸ್ಥಳ ಆಯ್ಕೆಮಾಡಿ', 'स्थान चुनें'),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final choice in q.choices) _choice(q, choice, width),
              ],
            ),
            if (answer == null)
              _button(
                'grove-submit',
                tr('Check', 'ಪರಿಶೀಲಿಸಿ', 'जाँचें'),
                submit,
              ),
            if (answer != null) ...[
              Text(
                answer!
                    ? tr('Correct', 'ಸರಿ', 'सही')
                    : tr(
                        'Review this station',
                        'ಈ ಸ್ಥಳವನ್ನು ಮತ್ತೊಮ್ಮೆ ನೋಡಿ',
                        'इस स्थान को फिर देखें',
                      ),
              ),
              _button(
                'grove-next-question',
                tr('Next', 'ಮುಂದೆ', 'आगे'),
                () => change(() {
                  if (page == 'assessment' && ++recapIndex < recap.length) {
                    question = recap[recapIndex];
                  } else if (page == 'practice') {
                    practiceIndex++;
                    question = _practiceQuestion();
                  } else {
                    question = null;
                  }
                  answer = null;
                  selected = null;
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  const _PathPainter(this.points);
  final List<Offset> points;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(points.first.dx * size.width, points.first.dy * size.height);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx * size.width, p.dy * size.height);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffd8b474)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _PathPainter oldDelegate) => false;
}
